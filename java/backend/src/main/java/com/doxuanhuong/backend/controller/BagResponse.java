package com.doxuanhuong.backend.controller;

import java.math.BigDecimal;
import java.util.List;

public record BagResponse(
        List<BagItemResponse> items,
        BigDecimal totalAmount
) {
}

