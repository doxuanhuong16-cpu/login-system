package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.BagItem;
import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.util.UUID;

public record BagItemResponse(
        UUID id,
        Integer quantity,
        String selectedSize,
        String selectedColor,
        BigDecimal lineTotal,
        OffsetDateTime createdAt,
        ProductResponse product
) {

    public static BagItemResponse from(BagItem bagItem) {
        BigDecimal price = bagItem.getProduct().getSalePrice() == null
                ? BigDecimal.ZERO
                : bagItem.getProduct().getSalePrice();

        return new BagItemResponse(
                bagItem.getId(),
                bagItem.getQuantity(),
                bagItem.getSelectedSize(),
                bagItem.getSelectedColor(),
                price.multiply(BigDecimal.valueOf(bagItem.getQuantity())),
                bagItem.getCreatedAt(),
                ProductResponse.from(bagItem.getProduct())
        );
    }
}

