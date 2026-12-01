import type { FastifyPluginAsync } from "fastify";
import { z } from "zod";
import { idParamSchema, notFound, optionalQuery } from "../lib/http.js";
import {
  createLog,
  deleteLog,
  findLogById,
  getLogStats,
  listLogs,
  updateLog,
} from "../repositories/logs.js";
import { findPointById, findPointByName } from "../repositories/points.js";
import { findPublicUsersByIds } from "../repositories/users.js";
import { refreshLevel } from "../repositories/levels.js";
import { notify } from "../repositories/notifications.js";

const userQuerySchema = z.object({
  userId: optionalQuery(z.coerce.number().int().positive()),
});

const logQuerySchema = userQuerySchema.extend({
  pointId: optionalQuery(z.coerce.number().int().positive()),
  limit: optionalQuery(z.coerce.number().int().min(1).max(100)),
});

const createLogSchema = z
  .object({
    date: z.iso.date(),
    /** 등록된 포인트를 골랐을 때만 온다. 목록에 없는 곳은 이름만 적는다 */
    pointId: z.number().int().positive().optional(),
    pointName: z.string().trim().min(1).max(100),
    maxDepth: z.number().positive().max(200),
    avgDepth: z.number().positive().max(200),
    bottomTime: z.number().int().positive().max(600),
    waterTemp: z.number().min(-2).max(40),
    visibility: z.number().min(0).max(100),
    suit: z.string().min(1),
    weight: z.number().min(0).max(50),
    tankStart: z.number().int().min(0).max(350),
    tankEnd: z.number().int().min(0).max(350),
    buddy: z.string().optional(),
    diveTime: z.string().regex(/^\d{2}:\d{2}$/).optional(),
    entryType: z.enum(["보트", "비치"]).optional(),
    current: z.enum(["없음", "약함", "보통", "강함"]).optional(),
    weather: z.enum(["맑음", "흐림", "비"]).optional(),
    waves: z.enum(["잔잔", "약간", "높음"]).optional(),
    tank: z.string().max(50).optional(),
    /** 끄면 포인트 상세의 "최근 회원 로그" 에 안 뜬다 */
    isPublic: z.boolean().default(true),
    sightings: z.array(z.string()).default([]),
    memo: z.string().default(""),
    rating: z.number().int().min(1).max(5),
  })
  .refine((v) => v.avgDepth <= v.maxDepth, { message: "평균 수심은 최대 수심보다 클 수 없습니다.", path: ["avgDepth"] })
  .refine((v) => v.tankEnd <= v.tankStart, { message: "종료 압력은 시작 압력보다 클 수 없습니다.", path: ["tankEnd"] });

type LogBody = z.infer<typeof createLogSchema>;

/**
 * 로그에 적을 포인트를 정한다.
 *
 * 바다는 등록된 포인트보다 훨씬 넓다 — 목록에 없는 곳에서 더 많이 다이빙한다.
 * 그래서 이름은 자유롭게 적고, 등록된 곳이면 id 를 같이 달아 둔다.
 * id 가 있어야 포인트 상세의 "최근 회원 로그" 에 뜬다.
 *
 * 고르지 않고 이름만 적었어도 등록된 곳과 같으면 연결해 준다 — 손으로 적었다는
 * 이유로 연결이 끊기면 아깝다.
 *
 * 돌려주는 값이 null 이면 "고른 id 가 없는 포인트" 라는 뜻이다.
 */
async function resolvePoint(body: LogBody) {
  if (body.pointId !== undefined) {
    const point = await findPointById(body.pointId);
    if (!point) return null;
    return { pointId: point.id, pointName: body.pointName };
  }
  const match = await findPointByName(body.pointName);
  return { pointId: match?.id ?? null, pointName: body.pointName };
}

export const logRoutes: FastifyPluginAsync = async (app) => {
  app.get("/logs", async (req) => {
    const q = logQuerySchema.parse(req.query);
    const logs = await listLogs(q);

    // 포인트 상세의 "최근 회원 로그" 는 남의 로그라 누가 썼는지 보여야 한다.
    // 내 로그북(userId 지정)에는 필요 없으니 그때는 조회하지 않는다.
    if (q.userId !== undefined) return logs;
    const users = await findPublicUsersByIds(logs.map((l) => l.userId));
    return logs.map((l) => ({ ...l, user: users.get(l.userId) ?? null }));
  });

  app.get("/logs/stats", async (req) => {
    const { userId } = userQuerySchema.parse(req.query);
    return await getLogStats(userId);
  });

  // 로그는 본인 것만 쓴다 — userId 를 본문으로 받으면 남의 로그북에 끼워넣을 수 있다
  app.post("/logs", { onRequest: app.requireAuth }, async (req, reply) => {
    const userId = req.authUser!.id;
    const body = createLogSchema.parse(req.body);
    const place = await resolvePoint(body);
    if (!place) return notFound(reply, "다이빙 포인트를 찾을 수 없습니다.");
    const log = await createLog({ ...body, userId, ...place });

    // 산호·고래는 로그 수가 조건이라 로그를 쓴 뒤에도 확인한다
    void refreshLevel(userId)
      .then((p) => {
        if (!p) return;
        return notify({
          userId,
          type: "운영",
          message: `축하합니다! 등급이 ${p.to} 로 올라갔어요.`,
          link: "/mypage",
        });
      })
      .catch((err) => req.log.warn({ err }, "등급 갱신 실패"));

    return reply.code(201).send(log);
  });

  /**
   * 로그 한 건.
   *
   * 비공개 로그는 본인에게만 보여준다 — 주소만 알면 남의 비공개 기록이
   * 보이면 "비공개" 가 아무 의미가 없다.
   */
  app.get("/logs/:id", async (req, reply) => {
    const { id } = idParamSchema.parse(req.params);
    const log = await findLogById(id);
    if (!log) return notFound(reply, "로그를 찾을 수 없습니다.");
    if (!log.isPublic && req.authUser?.id !== log.userId) {
      return notFound(reply, "로그를 찾을 수 없습니다.");
    }
    return log;
  });

  /**
   * 로그 수정 — 본인만.
   *
   * 운영진에게도 열어 두지 않는다. 남의 다이빙 기록(수심·시간)을 고치는 건
   * 운영이 할 일이 아니다. 문제가 되는 메모는 삭제로 처리한다.
   *
   * 본문은 작성과 같은 모양을 전부 받는다 — 화면이 폼 전체를 보내므로
   * 일부만 받는 것보다 어긋날 여지가 적다.
   */
  app.patch("/logs/:id", { onRequest: app.requireAuth }, async (req, reply) => {
    const { id } = idParamSchema.parse(req.params);
    const log = await findLogById(id);
    if (!log) return notFound(reply, "로그를 찾을 수 없습니다.");
    if (log.userId !== req.user.id) {
      return reply.code(403).send({ message: "내 로그만 고칠 수 있습니다." });
    }

    const body = createLogSchema.parse(req.body);
    const place = await resolvePoint(body);
    if (!place) return notFound(reply, "다이빙 포인트를 찾을 수 없습니다.");

    return await updateLog(id, { ...body, ...place });
  });

  /**
   * 로그 삭제 — 본인, 그리고 운영진.
   *
   * 운영진을 포함하는 이유: 공개 로그의 메모가 신고될 수 있고, 그때 지울 사람이 필요하다.
   * 등급은 다시 계산하지 않는다 — 승급만 하고 강등은 없다 (lib/levels.ts).
   */
  app.delete("/logs/:id", { onRequest: app.requireAuth }, async (req, reply) => {
    const { id } = idParamSchema.parse(req.params);
    const log = await findLogById(id);
    if (!log) return notFound(reply, "로그를 찾을 수 없습니다.");
    if (log.userId !== req.user.id && req.user.level !== "운영진") {
      return reply.code(403).send({ message: "내 로그만 지울 수 있습니다." });
    }

    await deleteLog(id);
    return reply.code(204).send();
  });
};
