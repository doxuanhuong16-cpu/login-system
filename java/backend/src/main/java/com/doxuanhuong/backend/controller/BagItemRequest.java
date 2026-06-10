package com.doxuanhuong.backend.controller;

public record BagItemRequest(
        Integer quantity,
        String selectedSize,
        String selectedColor
) {
}

