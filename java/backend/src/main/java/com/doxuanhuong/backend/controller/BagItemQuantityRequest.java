package com.doxuanhuong.backend.controller;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

public record BagItemQuantityRequest(
        @NotNull @Min(1) Integer quantity
) {
}

