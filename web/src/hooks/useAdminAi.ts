"use client";

// 이 파일이 하는 일: 관리자 "AI 명령" 탭의 상태 — 명령 보내기(미리보기) · 체크 · 저장 · 기록 보기 · 되돌리기.
// 미리보기는 DB 를 바꾸지 않습니다. 저장은 관리자가 체크한 줄만 보냅니다.
import { useCallback, useState } from "react";
import { applyAdminAi, errorMessage, getAdminAiEdits, proposeAdminAi, proposeAdminTranslate, undoAdminAiEdit } from "@/lib/api";
import { pickChanges, proposalKey, translateCommand, type TranslateLang } from "@/lib/adminAi";
import type { AiApplyResult, AiProposalPage, AiUndoResult } from "@/lib/types";
import { useAsync } from "./useAsync";

export function useAdminAi(token: string) {
  const [preview, setPreview] = useState<AiProposalPage | null>(null);
  const [previewCommand, setPreviewCommand] = useState(""); // 미리보기를 만든 명령(저장 기록에 남김)
  const [selected, setSelected] = useState<Set<string>>(new Set());
  const [busy, setBusy] = useState<"propose" | "apply" | number | null>(null); // 숫자 = 되돌리는 중인 기록 번호
  const [error, setError] = useState<string | null>(null);
  const [applied, setApplied] = useState<AiApplyResult | null>(null);
  const [undone, setUndone] = useState<AiUndoResult | null>(null);

  const loadEdits = useCallback(() => getAdminAiEdits(token), [token]);
  const edits = useAsync(loadEdits);

  async function propose(command: string, category: string) {
    setBusy("propose");
    setError(null);
    setApplied(null);
    setUndone(null);
    try {
      const page = await proposeAdminAi(token, command, category);
      setPreview(page);
      setPreviewCommand(command);
      setSelected(new Set(page.proposals.map(proposalKey))); // 처음에는 모두 체크. 관리자가 뺄 줄을 고릅니다
    } catch (e) {
      setError(errorMessage(e));
    } finally {
      setBusy(null);
    }
  }

  // 번역 제안: 명령 대신 언어만 보냅니다. 미리보기 · 저장 · 되돌리기는 위와 같은 길을 씁니다.
  async function translate(lang: TranslateLang) {
    setBusy("propose");
    setError(null);
    setApplied(null);
    setUndone(null);
    try {
      const page = await proposeAdminTranslate(token, lang);
      setPreview(page);
      setPreviewCommand(translateCommand(lang));
      setSelected(new Set(page.proposals.map(proposalKey)));
    } catch (e) {
      setError(errorMessage(e));
    } finally {
      setBusy(null);
    }
  }

  function toggle(key: string) {
    setSelected((old) => {
      const next = new Set(old);
      if (next.has(key)) next.delete(key);
      else next.add(key);
      return next;
    });
  }

  function toggleAll(on: boolean) {
    setSelected(on && preview ? new Set(preview.proposals.map(proposalKey)) : new Set());
  }

  async function apply() {
    if (!preview) return;
    const changes = pickChanges(preview.proposals, selected);
    if (changes.length === 0) return;
    setBusy("apply");
    setError(null);
    try {
      setApplied(await applyAdminAi(token, previewCommand, changes));
      setPreview(null); // 저장한 수정안은 닫습니다. 다시 하려면 명령을 새로 보냅니다
      edits.reload();
    } catch (e) {
      setError(errorMessage(e));
    } finally {
      setBusy(null);
    }
  }

  async function undo(editId: number) {
    setBusy(editId);
    setError(null);
    setApplied(null);
    try {
      setUndone(await undoAdminAiEdit(token, editId));
      edits.reload();
    } catch (e) {
      setError(errorMessage(e));
    } finally {
      setBusy(null);
    }
  }

  return { preview, selected, busy, error, applied, undone, edits, propose, translate, toggle, toggleAll, apply, undo };
}
