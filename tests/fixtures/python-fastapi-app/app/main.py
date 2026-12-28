from fastapi import FastAPI
from pydantic import BaseModel, Field

app = FastAPI(title="Catalog API")


class ItemCreate(BaseModel):
    sku: str = Field(min_length=3)
    price: float = Field(gt=0)


@app.post("/items", status_code=201)
def create_item(payload: ItemCreate) -> dict:
    return {"sku": payload.sku, "price": payload.price}
