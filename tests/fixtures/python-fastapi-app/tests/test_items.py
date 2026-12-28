from app.main import ItemCreate


def test_item_create_accepts_valid_payload():
    item = ItemCreate(sku="SKU-101", price=12.5)
    assert item.sku == "SKU-101"
