package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.FavoriteProduct;
import java.time.OffsetDateTime;
import java.util.UUID;

public record FavoriteProductResponse(
        UUID id,
        String selectedSize,
        String selectedColor,
        OffsetDateTime createdAt,
        ProductResponse product
) {

    public static FavoriteProductResponse from(FavoriteProduct favoriteProduct) {
        return new FavoriteProductResponse(
                favoriteProduct.getId(),
                favoriteProduct.getSelectedSize(),
                favoriteProduct.getSelectedColor(),
                favoriteProduct.getCreatedAt(),
                ProductResponse.from(favoriteProduct.getProduct())
        );
    }
}

