import { describe, expect, it } from "vitest";
import { AI_KEY_STORAGE, clearKey, isKeyShape, isRemembered, loadKey, maskKey, saveKey, type KeyStorage } from "./aiKey";

const GOOD = "AIzaUserKey_1234567890-abcdefghij";

function fakeStorage(initial: Record<string, string> = {}): KeyStorage & { data: Record<string, string> } {
  const data = { ...initial };
  return {
    data,
    getItem: (k) => (k in data ? data[k] : null),
    setItem: (k, v) => {
      data[k] = v;
    },
    removeItem: (k) => {
      delete data[k];
    },
  };
}

describe("isKeyShape", () => {
  it("영문 · 숫자 · _ · - · . 20~200자만 통과", () => {
    expect(isKeyShape(GOOD)).toBe(true);
    expect(isKeyShape("AQ.fake-key-for-tests_0000000000.abcdef")).toBe(true); // 마침표가 든 새 형식의 키
    expect(isKeyShape("short")).toBe(false);
    expect(isKeyShape("has space in the key 1234567890")).toBe(false);
    expect(isKeyShape("한글이들어간키1234567890abcdefgh")).toBe(false);
    expect(isKeyShape("x".repeat(201))).toBe(false);
  });
});

function stores(session: Record<string, string> = {}, local: Record<string, string> = {}) {
  return { session: fakeStorage(session), local: fakeStorage(local) };
}

const broken: KeyStorage = {
  getItem: () => {
    throw new Error("blocked");
  },
  setItem: () => {
    throw new Error("blocked");
  },
  removeItem: () => {
    throw new Error("blocked");
  },
};

describe("maskKey", () => {
  it("앞 4자만 보이고 나머지는 가린다", () => {
    expect(maskKey(GOOD)).toBe("AIza••••••••");
    expect(maskKey(GOOD)).not.toContain("User");
    expect(maskKey(GOOD)).not.toContain("ghij"); // 뒷자리도 보이지 않음
  });
  it("짧은 값은 통째로 가린다", () => {
    expect(maskKey("abc")).toBe("••••••••");
  });
});

describe("saveKey · loadKey · clearKey", () => {
  it("기본은 이 탭(sessionStorage)에 앞뒤 공백을 떼고 저장한다", () => {
    const s = stores();
    expect(saveKey(s, `  ${GOOD}\n`)).toEqual({ ok: true });
    expect(s.session.data[AI_KEY_STORAGE]).toBe(GOOD);
    expect(s.local.data[AI_KEY_STORAGE]).toBeUndefined();
    expect(loadKey(s)).toBe(GOOD);
    expect(isRemembered(s)).toBe(false);
  });

  it("이 기기에 기억하기를 고르면 localStorage 에 두고, 이 탭의 예전 키는 지운다", () => {
    const s = stores({ [AI_KEY_STORAGE]: "AIzaOldKeyInSession_1234567890" });
    expect(saveKey(s, GOOD, true)).toEqual({ ok: true });
    expect(s.local.data[AI_KEY_STORAGE]).toBe(GOOD);
    expect(s.session.data[AI_KEY_STORAGE]).toBeUndefined();
    expect(loadKey(s)).toBe(GOOD);
    expect(isRemembered(s)).toBe(true);
  });

  it("기억하기를 끄고 다시 저장하면 이 기기에 남은 키를 지운다", () => {
    const s = stores({}, { [AI_KEY_STORAGE]: GOOD });
    saveKey(s, GOOD, false);
    expect(s.local.data[AI_KEY_STORAGE]).toBeUndefined();
    expect(s.session.data[AI_KEY_STORAGE]).toBe(GOOD);
  });

  it("두 곳에 다 있으면 이 탭 것을 먼저 쓴다", () => {
    const other = "AIzaAnotherKeyInLocal_1234567890";
    expect(loadKey(stores({ [AI_KEY_STORAGE]: GOOD }, { [AI_KEY_STORAGE]: other }))).toBe(GOOD);
  });

  it("모양이 틀리면 저장하지 않고 까닭을 알려 준다", () => {
    const s = stores();
    const result = saveKey(s, "틀린 키");
    expect(result.ok).toBe(false);
    expect(result.ok === false && result.message).toBeTruthy();
    expect(loadKey(s)).toBeNull();
  });

  it("빈 값은 저장하지 않는다", () => {
    expect(saveKey(stores(), "   ").ok).toBe(false);
  });

  it("저장소에 모양이 틀린 값이 들어 있으면 없는 것으로 본다", () => {
    expect(loadKey(stores({ [AI_KEY_STORAGE]: "<script>" }))).toBeNull();
  });

  it("키 삭제는 두 곳 모두에서 지운다", () => {
    const s = stores({ [AI_KEY_STORAGE]: GOOD }, { [AI_KEY_STORAGE]: GOOD });
    clearKey(s);
    expect(loadKey(s)).toBeNull();
  });

  it("저장소를 쓸 수 없어도(사생활 보호 창 등) 오류를 던지지 않는다", () => {
    const s = { session: broken, local: broken };
    expect(loadKey(s)).toBeNull();
    expect(saveKey(s, GOOD).ok).toBe(false);
    expect(() => clearKey(s)).not.toThrow();
  });
});
