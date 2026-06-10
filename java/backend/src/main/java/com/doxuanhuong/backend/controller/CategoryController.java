package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.controller.CategoryResponse;
import com.doxuanhuong.backend.controller.ProductResponse;
import com.doxuanhuong.backend.repository.CategoryRepository;
import com.doxuanhuong.backend.repository.ProductRepository;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/categories")
@RequiredArgsConstructor
public class CategoryController {

    private final CategoryRepository categoryRepository;
    private final ProductRepository productRepository;

    @GetMapping
    public List<CategoryResponse> findCategories(
            @RequestParam(required = false) UUID parentId,
            @RequestParam(defaultValue = "false") boolean rootsOnly
    ) {
        List<CategoryResponse> categories;
        if (parentId != null) {
            categories = categoryRepository.findByParentId(parentId).stream()
                    .map(CategoryResponse::from)
                    .toList();
        } else if (rootsOnly) {
            categories = categoryRepository.findByParentIsNull().stream()
                    .map(CategoryResponse::from)
                    .toList();
        } else {
            categories = categoryRepository.findAll().stream()
                    .map(CategoryResponse::from)
                    .toList();
        }

        return categories.stream()
                .filter(category -> Boolean.TRUE.equals(category.active()))
                .sorted(Comparator
                        .comparing((CategoryResponse category) -> category.sortOrder() == null
                                ? Integer.MAX_VALUE
                                : category.sortOrder())
                        .thenComparing(category -> category.categoryName().toLowerCase()))
                .toList();
    }

    @GetMapping("/{id}/products")
    public List<ProductResponse> findProductsByCategory(@PathVariable UUID id) {
        String categoryName = categoryRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Category not found"))
                .getCategoryName();

        return productRepository.findCatalogProducts(true, null, null, categoryName.toLowerCase(Locale.ROOT)).stream()
                .map(ProductResponse::from)
                .toList();
    }
}

