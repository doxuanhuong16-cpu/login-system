package com.doxuanhuong.backend.controller;

import java.util.List;
import java.util.Map;

public record ProductReviewsSummaryResponse(
        Double averageRating,
        Integer totalRatings,
        Integer totalReviews,
        Map<Integer, Integer> distribution,
        List<ProductReviewResponse> reviews,
        Boolean currentUserReviewed
) {
}

