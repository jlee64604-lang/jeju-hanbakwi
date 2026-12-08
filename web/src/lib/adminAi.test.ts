import { describe, expect, it } from "vitest";
import { AI_FIELD_LABELS, formatAiValue, pickChanges, proposalKey, translateCommand } from "./adminAi";
import type { AiProposal } from "./types";

const proposals: AiProposal[] = [
  { spot_id: 1, title: "성산일출봉", field: "category", before: "관광지", after: "문화시설", reason: "" },
  { spot_id: 3, title: "만장굴", field: "theme_tags", before: [], after: ["체험", "아이와"], reason: "" },
];

describe("관리자 AI 명령 계산", () => {
  it("값을 사람이 읽는 글자로 바꾼다", () => {
    expect(formatAiValue("one_liner", "")).toBe("(비어 있음)");
    expect(formatAiValue("theme_tags", [])).toBe("(비어 있음)");
    expect(formatAiValue("theme_tags", ["바다", "사진"])).toBe("바다 · 사진");
    expect(formatAiValue("indoor", true)).toBe("실내");
    expect(formatAiValue("indoor", false)).toBe("실외");
  });

  it("체크한 줄만 저장 요청 모양으로 고른다", () => {
    const selected = new Set([proposalKey(proposals[1])]);
    expect(pickChanges(proposals, selected)).toEqual([
      { spot_id: 3, field: "theme_tags", before: [], after: ["체험", "아이와"] },
    ]);
    expect(pickChanges(proposals, new Set())).toEqual([]);
  });

  it("번역 칸도 이름이 있고, 빈 번역은 비어 있음으로 보인다", () => {
    for (const f of ["title.en", "title.zh", "one_liner.en", "one_liner.zh"] as const) {
      expect(AI_FIELD_LABELS[f]).toBeTruthy();
    }
    expect(formatAiValue("title.en", "")).toBe("(비어 있음)");
    expect(formatAiValue("one_liner.zh", "海上日出")).toBe("海上日出");
  });

  it("번역 제안의 저장 기록 명령 글", () => {
    expect(translateCommand("en")).toBe("여행지 번역 제안 (영어)");
    expect(translateCommand("zh")).toContain("繁體中文");
  });
});
