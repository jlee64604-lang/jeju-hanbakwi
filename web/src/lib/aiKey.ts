// 사용자가 설정 화면에 넣은 자기 AI(Gemini) 키를 이 브라우저에 보관하는 순수 함수입니다.
// 기본은 sessionStorage(이 탭을 닫으면 사라짐), "이 기기에 기억하기"를 고르면 localStorage 에 둡니다.
// AI 요청 때만 X-Gemini-Key 헤더로 서버에 보내고, 서버는 그 요청에만 쓰고 저장 · 출력하지 않습니다(docs/api.md).
// 저장소는 인자로 받아 테스트에서 가짜를 넣습니다. TAMRA 화면(public/tamra/planner.js 의 readUserKey)도 같은 이름으로 읽습니다.

/** 저장소 중 이 파일이 쓰는 3가지 함수만 요구합니다. */
export type KeyStorage = Pick<Storage, "getItem" | "setItem" | "removeItem">;

/** 키를 둘 두 곳: session(기본, 탭을 닫으면 사라짐) · local(이 기기에 기억하기). */
export type KeyStores = { session: KeyStorage; local: KeyStorage };

export const AI_KEY_STORAGE = "jeju-hanbakwi:ai-key";

/** 서버가 받는 모양과 같습니다: 영문 · 숫자 · _ · - · . 20~200자(마침표는 새 형식의 키에 들어 있습니다). 맞는 키인지는 서버에 묻습니다. */
export function isKeyShape(key: string): boolean {
  return /^[A-Za-z0-9_.-]{20,200}$/.test(key);
}

/** 화면에 보여 줄 때는 앞 4자만, 나머지는 가립니다. 키 전체를 화면에 다시 그리지 않습니다. */
export function maskKey(key: string): string {
  return key.length >= 8 ? `${key.slice(0, 4)}${"•".repeat(8)}` : "•".repeat(8);
}

function read(storage: KeyStorage): string | null {
  try {
    const value = storage.getItem(AI_KEY_STORAGE);
    return value && isKeyShape(value) ? value : null;
  } catch {
    return null;
  }
}

function remove(storage: KeyStorage): void {
  try {
    storage.removeItem(AI_KEY_STORAGE);
  } catch {
    /* 저장소를 쓸 수 없으면 지울 것도 없습니다 */
  }
}

/** 보관한 키를 읽습니다(이 탭 → 이 기기 순서). 없거나, 모양이 틀렸거나, 저장소를 쓸 수 없으면 null. */
export function loadKey(stores: KeyStores): string | null {
  return read(stores.session) ?? read(stores.local);
}

/** 키가 "이 기기에 기억하기"로 저장돼 있는지. */
export function isRemembered(stores: KeyStores): boolean {
  return read(stores.session) === null && read(stores.local) !== null;
}

export type SaveResult = { ok: true } | { ok: false; message: string };

/** 앞뒤 공백을 떼고 보관합니다. remember 면 이 기기(localStorage), 아니면 이 탭(sessionStorage).
 *  다른 쪽에 남은 예전 키는 지워, 키가 두 곳에 남지 않게 합니다. 모양이 틀리면 보관하지 않고 까닭을 돌려줍니다. */
export function saveKey(stores: KeyStores, raw: string, remember = false): SaveResult {
  const key = raw.trim();
  if (!key) return { ok: false, message: "키를 넣어 주세요." };
  if (!isKeyShape(key)) return { ok: false, message: "키 모양이 맞지 않아요. 공백 없이 통째로 붙여 넣었는지 확인해 주세요." };
  const [target, other] = remember ? [stores.local, stores.session] : [stores.session, stores.local];
  try {
    target.setItem(AI_KEY_STORAGE, key);
  } catch {
    return { ok: false, message: "이 브라우저에 저장할 수 없어요. 사생활 보호 창이면 일반 창에서 열어 주세요." };
  }
  remove(other);
  return { ok: true };
}

/** 두 곳 모두에서 지웁니다("키 삭제"). */
export function clearKey(stores: KeyStores): void {
  remove(stores.session);
  remove(stores.local);
}
