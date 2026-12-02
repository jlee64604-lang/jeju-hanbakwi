"""TAMRA JEJU 샘플 주소: 신화 · 전통주 · 향토음식 · 장소. 누구나 볼 수 있습니다. (모양 바꾸기는 services/tamra.py)

POST /tamra/oracle(AI 신탁 플래너)은 받아 넘기고 돌려주기만 합니다. 짜는 일은 services/tamra_oracle.py 가 합니다.
"""

import time
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException

from config import settings
from deps import get_tamra_oracle_asker
from repo import get_repo
from schemas import TamraItem, TamraList, TamraOracle, TamraOracleRequest
from services import tamra, tamra_oracle

router = APIRouter(prefix="/tamra", tags=["TAMRA JEJU"])


@router.get("/items", response_model=TamraList)
def list_items(
    category: Literal["myth", "spirit", "food", "place"] | None = None,
    course: Literal["seolmundae", "yeongdeung", "jacheongbi"] | None = None,
    weather: Literal["rain", "wind", "clear"] | None = None,
    repo=Depends(get_repo),
):
    rows = repo.list_tamra_items(category=category, course=course, weather=weather)
    items = [tamra.from_row(row) for row in rows]
    return {"notice": tamra.NOTICE, "total": len(items), "items": items}


@router.get("/items/{item_id}", response_model=TamraItem)
def get_item(item_id: str, repo=Depends(get_repo)):
    row = repo.get_tamra_item(item_id)
    if row is None:
        raise HTTPException(status_code=404, detail="TAMRA 항목을 찾을 수 없습니다.")
    return tamra.from_row(row)


@router.post("/oracle", response_model=TamraOracle)
def oracle(body: TamraOracleRequest, repo=Depends(get_repo), ask_ai=Depends(get_tamra_oracle_asker)):
    started = time.monotonic()
    try:
        result = tamra_oracle.make_oracle(body, repo, ask_ai=ask_ai, has_key=bool(settings.gemini_api_key))
    except tamra_oracle.NothingToPlan:
        raise HTTPException(status_code=422, detail="일정에 넣을 수 있는 곳(전통주 · 음식 · 장소)이 없어요.") from None
    tamra_oracle.record_usage(repo, result, int((time.monotonic() - started) * 1000))
    return result
