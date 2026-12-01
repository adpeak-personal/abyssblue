// 다이빙 포인트 저장소 (MySQL)
import { query, queryOne } from "../db/pool.js";
import type { Difficulty, DivePoint, Region } from "../types.js";
import { toPoint, type PointRow } from "./rows.js";
import type { RowDataPacket } from "mysql2";

export interface PointQuery {
  region?: Region;
  difficulty?: Difficulty;
  q?: string;
}

interface TempRow extends RowDataPacket {
  point_id: number;
  month: number;
  temp: string | number;
}

/** 포인트들의 월별 수온을 한 번에 읽어 id 별로 묶는다 (포인트마다 조회하면 N+1) */
async function waterTempsFor(ids: number[]) {
  const map = new Map<number, DivePoint["waterTemp"]>();
  if (ids.length === 0) return map;

  const rows = await query<TempRow>(
    `SELECT point_id, month, temp FROM dive_point_water_temps
      WHERE point_id IN (${ids.map(() => "?").join(",")})
      ORDER BY point_id, month`,
    ids,
  );
  for (const r of rows) {
    const list = map.get(r.point_id) ?? [];
    list.push({ month: r.month, temp: Number(r.temp) });
    map.set(r.point_id, list);
  }
  return map;
}

export async function listPoints(q: PointQuery = {}): Promise<DivePoint[]> {
  const where: string[] = [];
  const params: unknown[] = [];

  if (q.region) {
    where.push("region = ?");
    params.push(q.region);
  }
  if (q.difficulty) {
    where.push("difficulty = ?");
    params.push(q.difficulty);
  }
  if (q.q?.trim()) {
    // 이름·지역·설명과 생물 목록(JSON)까지 훑는다
    where.push("(name LIKE ? OR area LIKE ? OR country LIKE ? OR description LIKE ? OR marine_life LIKE ?)");
    const like = `%${q.q.trim()}%`;
    params.push(like, like, like, like, like);
  }

  const rows = await query<PointRow>(
    `SELECT * FROM dive_points ${where.length ? `WHERE ${where.join(" AND ")}` : ""} ORDER BY id`,
    params,
  );
  const temps = await waterTempsFor(rows.map((r) => r.id));
  return rows.map((r) => toPoint(r, temps.get(r.id) ?? []));
}

export async function findPointById(id: number): Promise<DivePoint | undefined> {
  const row = await queryOne<PointRow>("SELECT * FROM dive_points WHERE id = ?", [id]);
  if (!row) return undefined;
  const temps = await waterTempsFor([id]);
  return toPoint(row, temps.get(id) ?? []);
}

/**
 * 이름으로 등록된 포인트 찾기.
 *
 * 로그북에서 포인트를 손으로 적었을 때, 등록된 곳과 이름이 같으면 연결해 주려고 쓴다.
 * 고르지 않고 적었다고 포인트 상세의 "최근 회원 로그" 에서 빠지면 아깝다.
 *
 * 앞뒤 공백만 무시한다 — DB 콜레이션이 utf8mb4_0900_ai_ci 라 대소문자는 이미 같게 본다.
 */
export async function findPointByName(name: string): Promise<DivePoint | undefined> {
  const row = await queryOne<PointRow>("SELECT * FROM dive_points WHERE name = ?", [name.trim()]);
  if (!row) return undefined;
  const temps = await waterTempsFor([row.id]);
  return toPoint(row, temps.get(row.id) ?? []);
}
