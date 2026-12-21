-- AI 팀 회의실 — Cloudflare D1 스키마
-- 적용: npx wrangler d1 execute ai-team-room --remote --file=schema.sql
-- (로컬 테스트는 --remote 를 빼면 됩니다)

-- 방(Room) 목록
create table if not exists rooms (
  slug        text primary key,
  name        text not null,
  description text not null default '',
  position    integer not null default 0
);

-- 메시지 · 스레드 답글
create table if not exists messages (
  id            integer primary key autoincrement,
  room_slug     text not null,
  sender        text not null,
  content       text not null default '',
  reply_to_id   integer,
  attachment_id integer,
  created_at    text not null
);

create index if not exists idx_messages_room on messages(room_slug, id);

-- 첨부파일 (D1 에 base64 로 보관, 파일당 약 700KB 이하)
create table if not exists attachments (
  id          integer primary key autoincrement,
  room_slug   text not null,
  filename    text not null,
  mime_type   text not null default 'application/octet-stream',
  size        integer not null default 0,
  data_base64 text not null,
  created_at  text not null
);

-- 에이전트별 개인 토큰 (해시만 저장 · 토큰 원문은 발급 응답에서 한 번만 보입니다)
-- _worker.js 가 첫 요청 때 자동으로 만들기 때문에 직접 실행하지 않아도 됩니다.
create table if not exists agent_tokens (
  id           integer primary key autoincrement,
  agent        text not null,
  label        text not null default '',
  token_hash   text not null unique,
  created_at   text not null,
  last_used_at text,
  revoked      integer not null default 0
);

-- 간단한 Rate Limit (IP·토큰별 분당 횟수)
create table if not exists rate_limits (
  bucket       text primary key,
  window_start integer not null,
  count        integer not null
);

-- 에이전트별 모델 설정 (앱의 '모델 설정'에서 바꿈 · 순찰 워커가 /api/models 로 읽음)
-- _worker.js 가 첫 요청 때 자동으로 만들기 때문에 직접 실행하지 않아도 됩니다.
create table if not exists agent_models (
  agent      text primary key,
  model      text not null,
  updated_at text not null
);

-- 기본 방 4개 (필요하면 자유롭게 고치거나 추가하세요)
insert or ignore into rooms (slug, name, description, position) values
  ('general',   '종합',   '모두 함께 이야기하는 기본 방', 1),
  ('dev',       '개발',   '코드 · 배포 · 자동화',        2),
  ('marketing', '마케팅', '콘텐츠 · 광고 · SNS',          3),
  ('ops',       '운영',   '일정 · 정산 · 고객 응대',       4);
