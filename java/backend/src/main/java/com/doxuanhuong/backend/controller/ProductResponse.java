package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.Product;
import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

public record ProductResponse(
        UUID id,
        String slug,
        String productName,
        String brand,
        String sku,
        BigDecimal salePrice,
        BigDecimal comparePrice,
        BigDecimal buyingPrice,
        Integer quantity,
        String shortDescription,
        String image,
        List<String> galleryImages,
        String placeholder,
        String productDescription,
        String productType,
        Double rating,
        Integer reviewCount,
        List<String> colors,
        List<String> sizes,
        Boolean published,
        Boolean disableOutOfStock,
        String note,
        OffsetDateTime createdAt,
        OffsetDateTime updatedAt,
        List<TagResponse> tags,
        List<CategoryResponse> categories
) {

    public static ProductResponse from(Product product) {
        List<TagResponse> tags = product.getTags().stream()
                .sorted(Comparator.comparing(tag -> tag.getTagName().toLowerCase()))
                .map(TagResponse::from)
                .toList();
        List<CategoryResponse> categories = product.getCategories().stream()
                .sorted(Comparator.comparing(category -> category.getCategoryName().toLowerCase()))
                .map(CategoryResponse::from)
                .toList();

        return new ProductResponse(
                product.getId(),
                product.getSlug(),
                product.getProductName(),
                product.getBrand(),
                product.getSku(),
                product.getSalePrice(),
                product.getComparePrice(),
                product.getBuyingPrice(),
                product.getQuantity(),
                product.getShortDescription(),
                resolveImageUrl(product.getImage()),
                splitCsv(product.getGalleryImages()).stream()
                        .map(ProductResponse::resolveImageUrl)
                        .toList(),
                product.getPlaceholder(),
                product.getProductDescription(),
                product.getProductType(),
                product.getRating(),
                product.getReviewCount(),
                splitCsv(product.getColors()),
                splitCsv(product.getSizes()),
                product.getPublished(),
                product.getDisableOutOfStock(),
                product.getNote(),
                product.getCreatedAt(),
                product.getUpdatedAt(),
                tags,
                categories
        );
    }

    private static List<String> splitCsv(String value) {
        if (value == null || value.isBlank()) {
            return List.of();
        }

        return Arrays.stream(value.split(","))
                .map(String::trim)
                .filter(item -> !item.isBlank())
                .toList();
    }

    private static String resolveImageUrl(String value) {
        if (value == null || value.isBlank()) {
            return value;
        }
        if (value.startsWith("http://") || value.startsWith("https://")) {
            return value;
        }
        if (!value.startsWith("/")) {
            return value;
        }

        try {
            return ServletUriComponentsBuilder
                    .fromCurrentContextPath()
                    .path(value)
                    .toUriString();
        } catch (IllegalStateException exception) {
            return value;
        }
    }
}

