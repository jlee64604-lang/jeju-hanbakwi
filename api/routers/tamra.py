"""TAMRA JEJU 샘플 주소: 신화 · 전통주 · 향토음식 · 장소. 누구나 볼 수 있습니다. (모양 바꾸기는 services/tamra.py)"""

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException

from repo import get_repo
from schemas import TamraItem, TamraList
from services import tamra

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
