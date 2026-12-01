// 회원을 하나 만든다.
//
//   npm run member:create -- <이메일> <닉네임>              무엇이 만들어지는지 보여주기만
//   npm run member:create -- <이메일> <닉네임> --yes         실제 생성
//   npm run member:create -- <이메일> <닉네임> --level 강사  등급 지정 (기본 새싹)
//
// 비밀번호는 MEMBER_PASSWORD 환경변수로 받는다 — 인자로 주면 셸 기록에 남는다.
//
// 왜 필요한가: 가입에는 휴대폰 인증이 필요한데 알리고 키가 없으면 문자가 안 간다.
// 그 상태에서 테스트 계정을 만들 방법이 없어서 이 스크립트를 둔다.
// 운영진 계정은 scripts/ensure-admins.ts 가 따로 관리한다.
import "dotenv/config";
import type { RowDataPacket } from "mysql2";
import { closePool, execute, queryOne } from "../src/db/pool.js";
import { describeTarget, getDbConfig } from "../src/db/config.js";
import { hashPassword } from "../src/lib/password.js";
import { isReservedEmail, RESERVED_EMAIL_MESSAGE } from "../src/lib/reserved-email.js";
import type { MemberLevel } from "../src/types.js";

const LEVELS: MemberLevel[] = ["새싹", "물방울", "파도", "산호", "고래", "강사", "운영진"];

const args = process.argv.slice(2);
const confirmed = args.includes("--yes");
const levelAt = args.indexOf("--level");
const level = (levelAt >= 0 ? args[levelAt + 1] : "새싹") as MemberLevel;

// 플래그와 --level 의 값을 뺀 나머지가 이메일·닉네임이다.
// indexOf 는 없을 때 -1 이라, 자리로 걸러야 한다 (값으로 비교하면 -1+1=0 번째가 걸린다)
const positional = args.filter(
  (a, i) => !a.startsWith("--") && !(levelAt >= 0 && i === levelAt + 1),
);
const [email, nickname] = positional;

function die(message: string): never {
  console.error(`❌ ${message}`);
  process.exit(1);
}

if (!email || !nickname) {
  die("사용법:  npm run member:create -- <이메일> <닉네임> [--level 등급] [--yes]");
}
if (!LEVELS.includes(level)) die(`등급은 ${LEVELS.join(" / ")} 중 하나여야 합니다.`);
// 가입 화면과 같은 규칙으로 막는다 — 스크립트로 우회할 수 있으면 막는 의미가 없다
if (isReservedEmail(email)) die(RESERVED_EMAIL_MESSAGE);

const password = process.env.MEMBER_PASSWORD;
if (!password) die("MEMBER_PASSWORD 가 없습니다. 비밀번호를 환경변수로 넘겨주세요.");

interface UserRow extends RowDataPacket {
  id: number;
  email: string;
  nickname: string;
  level: MemberLevel;
}

async function main() {
  console.log(`대상 DB: ${describeTarget(getDbConfig())}\n`);

  // 이메일·닉네임 모두 유일값이다. 먼저 잡지 않으면 INSERT 가 터진다
  const byEmail = await queryOne<UserRow>("SELECT id, nickname FROM users WHERE email = ?", [email]);
  if (byEmail) die(`${email} 은(는) 이미 있습니다 (닉네임 "${byEmail.nickname}").`);

  const byNick = await queryOne<UserRow>("SELECT id, email FROM users WHERE nickname = ?", [nickname]);
  if (byNick) die(`닉네임 "${nickname}" 은(는) 이미 ${byNick.email} 가 쓰고 있습니다.`);

  console.table([{ 이메일: email, 닉네임: nickname, 등급: level }]);

  if (!confirmed) {
    console.log("\n실제로 만들려면 뒤에 --yes 를 붙이세요.");
    return;
  }

  await execute(
    `INSERT INTO users (email, password_hash, nickname, avatar_color, level,
       cert_agency, cert_level, total_dives, bio, joined_at)
     VALUES (?,?,?,?,?,?,?,0,'',CURDATE())`,
    [email, await hashPassword(password!), nickname, "#0e7490", level, "PADI", "Open Water Diver"],
  );

  const made = await queryOne<UserRow>(
    "SELECT id, email, nickname, level FROM users WHERE email = ?",
    [email],
  );
  console.log("\n✅ 만들었습니다");
  console.table([made]);
  console.log(
    "\n휴대폰 번호는 비워 뒀습니다 — 번호가 필요한 기능(비밀번호 찾기)은 이 계정으로 쓸 수 없습니다.",
  );
}

try {
  await main();
} finally {
  await closePool();
}
