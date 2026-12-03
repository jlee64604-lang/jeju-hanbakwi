"use client";

// 이 파일이 하는 일: 이 브라우저에 보관한 내 AI 키를 읽고 · 저장하고 · 지우고 · 서버에 확인하는 훅.
// 보관 규칙은 lib/aiKey.ts, 서버 호출은 lib/api.ts 에 있습니다.
// 키는 이 탭(sessionStorage, 기본) 또는 이 기기(localStorage, "이 기기에 기억하기")에 둡니다.
// 다른 탭이나 다른 컴포넌트에서 키가 바뀌어도 따라가도록 useSyncExternalStore 로 구독합니다.
import { useCallback, useState, useSyncExternalStore } from "react";
import { checkAiKey, errorMessage } from "@/lib/api";
import { clearKey, isRemembered, loadKey, maskKey, saveKey, type KeyStores, type SaveResult } from "@/lib/aiKey";

const CHANGED = "jeju-hanbakwi:ai-key-changed"; // 같은 탭 안에서 바뀐 것을 알리는 신호

/** 이 브라우저의 두 저장소(브라우저에서만 부르세요). */
export function browserKeyStores(): KeyStores {
  return { session: window.sessionStorage, local: window.localStorage };
}

function subscribe(onChange: () => void) {
  window.addEventListener("storage", onChange); // 다른 탭에서 바뀜
  window.addEventListener(CHANGED, onChange); // 이 탭에서 바뀜
  return () => {
    window.removeEventListener("storage", onChange);
    window.removeEventListener(CHANGED, onChange);
  };
}

export type KeyCheckState = { state: "idle" } | { state: "checking" } | { state: "done"; ok: boolean; message: string };

export function useAiKey() {
  // 서버가 만든 첫 화면에서는 null(키 없음)로 그립니다. 브라우저에서 이어 붙은 뒤 실제 값으로 바뀝니다.
  const key = useSyncExternalStore(
    subscribe,
    () => loadKey(browserKeyStores()),
    () => null,
  );
  const [check, setCheck] = useState<KeyCheckState>({ state: "idle" });

  const remembered = useSyncExternalStore(
    subscribe,
    () => isRemembered(browserKeyStores()),
    () => false,
  );

  /** 보관한 키가 쓸 수 있는 키인지 서버에 묻습니다(작은 테스트 호출 — 글을 만들지 않아 요금 없음). */
  const runCheck = useCallback(async () => {
    const current = loadKey(browserKeyStores());
    if (!current) return;
    setCheck({ state: "checking" });
    try {
      const result = await checkAiKey(current);
      setCheck({ state: "done", ok: result.ok, message: result.message });
    } catch (e) {
      setCheck({ state: "done", ok: false, message: errorMessage(e) });
    }
  }, []);

  /** 저장하고 곧바로 쓸 수 있는 키인지 확인합니다. */
  const save = useCallback((raw: string, remember = false): SaveResult => {
    const result = saveKey(browserKeyStores(), raw, remember);
    if (result.ok) {
      setCheck({ state: "idle" });
      window.dispatchEvent(new Event(CHANGED));
      void runCheck();
    }
    return result;
  }, [runCheck]);

  const clear = useCallback(() => {
    clearKey(browserKeyStores());
    setCheck({ state: "idle" });
    window.dispatchEvent(new Event(CHANGED));
  }, []);

  return { hasKey: key !== null, masked: key ? maskKey(key) : null, remembered, save, clear, check, runCheck };
}
