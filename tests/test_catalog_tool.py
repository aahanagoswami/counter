from counter.tools.catalog_tool import check_inventory, get_product_details, search_products


class TestSearchProducts:
    def test_search_by_keyword(self) -> None:
        results = search_products("headphones")
        assert len(results) >= 1
        assert any("Headphones" in r["name"] for r in results)

    def test_search_by_category(self) -> None:
        results = search_products("", category="electronics")
        assert len(results) >= 1
        assert all(r["category"] == "electronics" for r in results)

    def test_search_with_category_filter(self) -> None:
        results = search_products("headphones", category="clothing")
        assert len(results) == 0

    def test_search_no_results(self) -> None:
        results = search_products("xyznonexistent")
        assert len(results) == 0

    def test_search_max_results(self) -> None:
        results = search_products("", category="electronics", max_results=2)
        assert len(results) <= 2

    def test_search_matches_description(self) -> None:
        results = search_products("bluetooth")
        assert len(results) >= 1


class TestGetProductDetails:
    def test_found(self) -> None:
        product = get_product_details("PROD-001")
        assert product is not None
        assert product["id"] == "PROD-001"
        assert "name" in product
        assert "price" in product
        assert "inventory_count" in product

    def test_not_found(self) -> None:
        product = get_product_details("PROD-999")
        assert product is None


class TestCheckInventory:
    def test_in_stock(self) -> None:
        result = check_inventory("PROD-001")
        assert result["in_stock"] is True
        assert result["inventory_count"] > 0

    def test_out_of_stock(self) -> None:
        result = check_inventory("PROD-003")
        assert result["in_stock"] is False
        assert result["inventory_count"] == 0

    def test_not_found(self) -> None:
        result = check_inventory("PROD-999")
        assert "error" in result
        assert result["product_id"] == "PROD-999"
