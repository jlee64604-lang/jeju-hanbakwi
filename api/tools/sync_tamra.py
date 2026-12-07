"""TAMRA JEJU 샘플 20건(data/tamra_samples.json)을 DB 의 tamra_items 표에 넣는 도구.

api 폴더에서 실행합니다. 여러 번 실행해도 같은 id 는 새 값으로 고쳐질 뿐 늘어나지 않습니다.

  python -m tools.sync_tamra             DB 에 넣기
  python -m tools.sync_tamra --dry-run   DB 에 넣지 않고 무엇을 넣을지만 보기

먼저 표가 있어야 합니다: supabase/migrations/005_tamra.sql
주의: 관리자 화면에서 고친 샘플 20건의 내용은 파일 값으로 돌아갑니다(숨김 상태 · 관리자가 추가한 항목은 그대로).
샘플 파일을 다시 만들려면(사진 라이선스 다시 확인): 저장소 맨 위에서 python3 tools/build_tamra_samples.py
"""

import argparse
from collections import Counter

from services.tamra import load_samples, to_row


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--dry-run", action="store_true", help="DB 에 넣지 않고 결과만 보기")
    args = parser.parse_args()

    rows = [to_row(item, index) for index, item in enumerate(load_samples())]
    print(f"샘플 {len(rows)}건:", dict(Counter(row["category"] for row in rows)))
    for row in rows[:3]:
        print(f"  예) {row['id']} | {row['name']['ko']} | {row['course']} | 사진 {row['image']['license'] if row['image'] else '없음'}")
    if args.dry_run:
        return

    from repo import get_repo  # dry-run 은 DB 설정 없이도 되게, 여기서 불러옵니다
    count = get_repo().upsert_tamra_items(rows)
    print(f"DB 에 {count}건을 넣었습니다(이미 있던 것은 새 값으로 고침).")


if __name__ == "__main__":
    main()
