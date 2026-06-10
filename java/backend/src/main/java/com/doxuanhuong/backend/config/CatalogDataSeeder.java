package com.doxuanhuong.backend.config;

import com.doxuanhuong.backend.entity.Category;
import com.doxuanhuong.backend.entity.Product;
import com.doxuanhuong.backend.entity.ProductCategory;
import com.doxuanhuong.backend.entity.Tag;
import com.doxuanhuong.backend.repository.CategoryRepository;
import com.doxuanhuong.backend.repository.ProductCategoryRepository;
import com.doxuanhuong.backend.repository.ProductRepository;
import com.doxuanhuong.backend.repository.TagRepository;
import java.math.BigDecimal;
import java.util.List;
import java.util.Locale;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.transaction.annotation.Transactional;

@Configuration
@RequiredArgsConstructor
public class CatalogDataSeeder {

    private final CategoryRepository categoryRepository;
    private final ProductRepository productRepository;
    private final ProductCategoryRepository productCategoryRepository;
    private final TagRepository tagRepository;
    private final CatalogCategorySeeder catalogCategorySeeder;

    @Bean
    @Order(1)
    CommandLineRunner seedCatalogData() {
        return args -> seed();
    }

    @Transactional
    void seed() {
        CatalogCategorySeeder.SeededCategories seededCategories = catalogCategorySeeder.seedCategories();
        Category women = seededCategories.women();
        Category newCategory = seededCategories.newCategory();
        Category clothes = seededCategories.clothes();
        Category dresses = seededCategories.dresses();
        Category basics = seededCategories.basics();
        Category tops = seededCategories.tops();

        Tag sale = findOrCreateTag("Sale");
        Tag newArrival = findOrCreateTag("New");
        Tag featured = findOrCreateTag("Featured");

        createProductIfMissing(new ProductSeed(
                "Evening Dress",
                "evening-dress",
                "SKU-EVN-001",
                "sale",
                "Elegant blush dress for evening events.",
                "A soft evening dress with a fitted waist and lightweight drape.",
                localProductImage("sale", 1),
                "bg:#f1d7d4",
                "12.00",
                "15.00",
                18,
                List.of(sale, featured),
                List.of(women, dresses)
        ));
        createProductIfMissing(new ProductSeed(
                "Sport Dress",
                "sport-dress",
                "SKU-SPT-002",
                "sale",
                "Comfortable dress with a clean sporty shape.",
                "A versatile sport-inspired dress made for movement and easy styling.",
                localProductImage("sale", 2),
                "bg:#d8dde2",
                "19.00",
                "22.00",
                22,
                List.of(sale),
                List.of(women, clothes)
        ));
        createProductIfMissing(new ProductSeed(
                "Striped Dress",
                "dress-striped",
                "SKU-SPT-003",
                "sale",
                "Striped style sporty top dress.",
                "A comfortable striped pattern sport dress for active everyday styling.",
                localProductImage("sale", 3),
                "bg:#eee8e0",
                "11.00",
                "14.00",
                14,
                List.of(sale),
                List.of(women, dresses)
        ));
        createProductIfMissing(new ProductSeed(
                "Dress",
                "dress",
                "SKU-DSS-004",
                "new",
                "Elegant evening dress for special occasions.",
                "A sophisticated dress with a flattering silhouette for formal events.",
                catalogImage("women-dress,fashion", "product-dress"),
                "bg:#c7d1da",
                "10.00",
                null,
                30,
                List.of(newArrival, featured),
                List.of(women, clothes, newCategory)
        ));
        createProductIfMissing(new ProductSeed(
                "White Shirt",
                "white-shirt",
                "SKU-SHT-005",
                "new",
                "Crisp everyday shirt for clean outfits.",
                "An easy white shirt with a relaxed fit for daily styling.",
                catalogImage("women-white-shirt,fashion", "product-white-shirt"),
                "bg:#f5f5f0",
                "18.00",
                null,
                45,
                List.of(newArrival),
                List.of(women, basics, newCategory)
        ));
        createProductIfMissing(new ProductSeed(
                "Outfit",
                "outfit",
                "SKU-UTF-006",
                "new",
                "Casual daily outfit matching set.",
                "Coordinated top and bottom set for seamless everyday comfort.",
                catalogImage("women-outfit,fashion", "product-outfit"),
                "bg:#f0d5dc",
                "24.00",
                null,
                20,
                List.of(newArrival),
                List.of(women, dresses, newCategory)
        ));

        createProductIfMissing(new ProductSeed(
                "Pullover",
                "pullover",
                "SKU-PLV-007",
                "normal",
                "Warm knitted pullover.",
                "A comfortable, relaxed fit pullover knitted from soft yarns.",
                catalogImage("women-pullover,sweater", "product-pullover"),
                "bg:#c7d1da",
                "51.00",
                null,
                15,
                List.of(),
                List.of(women, clothes, tops)
        ));
        createProductIfMissing(new ProductSeed(
                "Blouse",
                "blouse",
                "SKU-BLS-008",
                "normal",
                "Elegant daily blouse.",
                "A light, flowing blouse suitable for formal and casual styling.",
                catalogImage("women-blouse,fashion", "product-blouse"),
                "bg:#ececec",
                "34.00",
                null,
                25,
                List.of(),
                List.of(women, clothes, tops)
        ));
        createProductIfMissing(new ProductSeed(
                "T-shirt",
                "t-shirt",
                "SKU-TSH-009",
                "normal",
                "Basic striped casual t-shirt.",
                "Comfortable striped crewneck t-shirt made of organic cotton.",
                catalogImage("women-t-shirt,fashion", "product-t-shirt"),
                "bg:#f5f5f0",
                "12.00",
                null,
                50,
                List.of(),
                List.of(women, clothes, tops)
        ));
        createProductIfMissing(new ProductSeed(
                "Shirt",
                "shirt",
                "SKU-SRT-010",
                "normal",
                "Flannel check pattern shirt.",
                "A soft flannel check shirt with a classic button-down collar.",
                catalogImage("women-shirt,flannel", "product-shirt"),
                "bg:#d8dde2",
                "51.00",
                null,
                12,
                List.of(),
                List.of(women, clothes, tops)
        ));

        seedCategoryCatalogProducts(women, clothes);
        seedTopsFilterProducts(women, clothes, tops);
        seedCatalogFilterProducts(women, clothes);
        updateExistingSaleImages();
    }

    private void updateExistingSaleImages() {
        updateProductImage("evening-dress", localProductImage("sale", 1));
        updateProductImage("sport-dress", localProductImage("sale", 2));
        updateProductImage("dress-striped", localProductImage("sale", 3));
    }

    private void updateProductImage(String slug, String image) {
        productRepository.findBySlug(slug).ifPresent(product -> {
            product.setImage(image);
            product.setGalleryImages(buildGalleryImages(image, product.getSlug()));
            productRepository.save(product);
        });
    }

    private void seedTopsFilterProducts(Category women, Category clothes, Category tops) {
        List.of("T-shirts", "Crop tops", "Sleeveless", "Shirts").forEach(categoryName -> {
            Category category = categoryRepository.findByCategoryNameIgnoreCase(categoryName)
                    .orElseThrow(() -> new RuntimeException(categoryName + " category not found"));
            String categorySlug = toSlug(categoryName);
            String skuPrefix = toSkuPrefix(categorySlug);

            for (int index = 1; index <= 10; index++) {
                String productName = categoryName + " Style " + index;
                String slug = categorySlug + "-style-" + index;
                String price = String.format(Locale.ROOT, "%d.00", 14 + index * 2);

                createProductIfMissing(new ProductSeed(
                        productName,
                        slug,
                        "SKU-TOP-" + skuPrefix + "-" + String.format(Locale.ROOT, "%03d", index),
                        "normal",
                        "Fresh " + categoryName.toLowerCase(Locale.ROOT) + " style for daily outfits.",
                        "A curated " + categoryName.toLowerCase(Locale.ROOT)
                                + " product with easy styling and a comfortable fit.",
                        categoryImageUrl(categorySlug, index),
                        "bg:#f5f5f0",
                        price,
                        null,
                        12 + index,
                        List.of(),
                        List.of(women, clothes, tops, category)
                ));
            }
        });
    }

    private void seedCatalogFilterProducts(Category women, Category clothes) {
        catalogCategorySeeder.catalogFilterGroups().forEach(group -> {
            Category parent = categoryRepository.findByCategoryNameIgnoreCase(group.parentName())
                    .orElseThrow(() -> new RuntimeException(group.parentName() + " category not found"));
            String parentSlug = toSlug(group.parentName());

            group.childNames().forEach(categoryName -> {
                Category category = categoryRepository.findByCategoryNameIgnoreCase(categoryName)
                        .orElseThrow(() -> new RuntimeException(categoryName + " category not found"));
                String categorySlug = toSlug(categoryName);
                String skuPrefix = toSkuPrefix(parentSlug + "-" + categorySlug);

                for (int index = 1; index <= 10; index++) {
                    String productName = categoryName + " Outfit " + index;
                    String slug = parentSlug + "-" + categorySlug + "-outfit-" + index;
                    String price = String.format(Locale.ROOT, "%d.00", 16 + index * 3);

                    createProductIfMissing(new ProductSeed(
                            productName,
                            slug,
                            "SKU-FLT-" + skuPrefix + "-" + String.format(Locale.ROOT, "%03d", index),
                            "normal",
                            "Fresh " + categoryName.toLowerCase(Locale.ROOT) + " style for daily outfits.",
                            "A curated " + categoryName.toLowerCase(Locale.ROOT)
                                    + " product with easy styling and a comfortable fit.",
                            subcategoryImageUrl(parentSlug, categorySlug, index),
                            "bg:#f5f5f0",
                            price,
                            null,
                            14 + index,
                            List.of(),
                            List.of(women, clothes, parent, category)
                    ));
                }
            });
        });
    }

    private void seedCategoryCatalogProducts(Category women, Category clothes) {
        List.of(
                "Tops",
                "Shirts & Blouses",
                "Cardigans & Sweaters",
                "Knitwear",
                "Blazers",
                "Outerwear",
                "Pants",
                "Jeans",
                "Shorts",
                "Skirts",
                "Dresses",
                "Basics"
        ).forEach(categoryName -> {
            Category category = categoryRepository.findByCategoryNameIgnoreCase(categoryName)
                    .orElseThrow(() -> new RuntimeException(categoryName + " category not found"));
            String categorySlug = toSlug(categoryName);
            String skuPrefix = toSkuPrefix(categorySlug);

            for (int index = 1; index <= 10; index++) {
                String productName = categoryName + " Look " + index;
                String slug = categorySlug + "-look-" + index;
                String price = String.format(Locale.ROOT, "%d.00", 18 + index * 3);

                createProductIfMissing(new ProductSeed(
                        productName,
                        slug,
                        "SKU-" + skuPrefix + "-" + String.format(Locale.ROOT, "%03d", index),
                        "normal",
                        "Fresh " + categoryName.toLowerCase(Locale.ROOT) + " style for daily outfits.",
                        "A curated " + categoryName.toLowerCase(Locale.ROOT)
                                + " product with easy styling and a comfortable fit.",
                        categoryImageUrl(categorySlug, index),
                        "bg:#f5f5f0",
                        price,
                        null,
                        10 + index,
                        List.of(),
                        List.of(women, clothes, category)
                ));
            }
        });

    }

    private String categoryImageUrl(String categorySlug, int index) {
        return localProductImage(imagePrefixForCategory(categorySlug), index);
    }

    private String subcategoryImageUrl(String parentSlug, String categorySlug, int index) {
        return localProductImage(imagePrefixForCategory(categorySlug), index);
    }

    private String categoryKeywords(String categorySlug) {
        return switch (categorySlug) {
            case "women" -> "women-fashion,outfit";
            case "men" -> "men-fashion,outfit";
            case "kids" -> "kids-fashion,clothes";
            case "new" -> "women-fashion,new-outfit";
            case "clothes" -> "women-clothes,outfit";
            case "shoes" -> "women-shoes,heels,sneakers";
            case "accessories" -> "fashion-accessories,bag,jewelry";
            case "tops", "t-shirts", "crop-tops", "sleeveless", "basic-tees", "tank-tops",
                    "long-sleeves", "essential-tops" -> "women-top,fashion";
            case "shirts", "shirts-and-blouses", "button-shirts", "soft-blouses",
                    "satin-blouses", "denim-shirts" -> "women-shirt,blouse,fashion";
            case "cardigans-and-sweaters", "cardigans", "pullovers", "sweaters",
                    "hoodies", "knitwear", "knit-tops", "knit-cardigans", "knit-sets" ->
                    "women-sweater,knitwear";
            case "blazers", "long-blazers", "cropped-blazers", "suit-blazers",
                    "casual-blazers" -> "women-blazer,fashion";
            case "outerwear", "jackets", "coats", "trench-coats", "vests" ->
                    "women-jacket,coat,fashion";
            case "pants", "wide-leg-pants", "trousers", "joggers", "cargo-pants" ->
                    "women-pants,fashion";
            case "jeans", "skinny-jeans", "straight-jeans", "mom-jeans", "wide-jeans" ->
                    "women-jeans,denim";
            case "shorts", "denim-shorts", "tailored-shorts", "linen-shorts", "sport-shorts" ->
                    "women-shorts,fashion";
            case "skirts", "mini-skirts", "midi-skirts", "pleated-skirts", "denim-skirts" ->
                    "women-skirt,fashion";
            case "dresses", "short-dresses", "maxi-dresses", "evening-dresses",
                    "casual-dresses", "knit-dresses" -> "women-dress,fashion";
            case "basics" -> "basic-clothes,women-fashion";
            default -> "women-fashion,clothes";
        };
    }

    private Tag findOrCreateTag(String name) {
        return tagRepository.findByTagNameIgnoreCase(name)
                .orElseGet(() -> tagRepository.save(Tag.builder()
                        .tagName(name)
                        .build()));
    }

    private String toSlug(String value) {
        return value.toLowerCase(Locale.ROOT)
                .replace("&", "and")
                .replaceAll("[^a-z0-9]+", "-")
                .replaceAll("(^-|-$)", "");
    }

    private String toSkuPrefix(String slug) {
        String compact = slug.replace("-", "").toUpperCase(Locale.ROOT);
        return compact.substring(0, Math.min(compact.length(), 6));
    }

    private String resolveBrand(String slug) {
        int index = Math.abs(slug.hashCode()) % 5;
        return switch (index) {
            case 0 -> "Mango";
            case 1 -> "Dorothy Perkins";
            case 2 -> "Topshop";
            case 3 -> "LOST Ink";
            default -> "H&M";
        };
    }

    private Double resolveRating(String slug) {
        return 3.5 + (Math.abs(slug.hashCode()) % 15) / 10.0;
    }

    private Integer resolveReviewCount(String slug) {
        return 3 + Math.abs(slug.hashCode()) % 38;
    }

    private String resolveColors(String slug) {
        int index = Math.abs(slug.hashCode()) % 4;
        return switch (index) {
            case 0 -> "Black,White,Red";
            case 1 -> "Black,Blue,Beige";
            case 2 -> "White,Pink,Brown";
            default -> "Black,Gray,Navy";
        };
    }

    private String buildGalleryImages(String mainImage, String slug) {
        String prefix = imagePrefixForCategory(slug);
        int count = imageFiles(prefix).length;
        int offset = Math.floorMod(slug.hashCode(), count) + 1;
        String detailOne = localProductImage(prefix, offset);
        String detailTwo = localProductImage(prefix, offset % count + 1);
        if (detailOne.equals(mainImage)) {
            detailOne = localProductImage(prefix, offset % count + 1);
        }
        if (detailTwo.equals(mainImage) || detailTwo.equals(detailOne)) {
            detailTwo = localProductImage(prefix, (offset + 1) % count + 1);
        }
        return String.join(",", mainImage, detailOne, detailTwo);
    }

    private String catalogImage(String keywords, String lockKey) {
        String prefix = imagePrefixForCategory(keywords + "," + lockKey);
        int index = Math.floorMod(lockKey.hashCode(), imageFiles(prefix).length) + 1;
        return localProductImage(prefix, index);
    }

    private String imagePrefixForCategory(String value) {
        String normalized = value.toLowerCase(Locale.ROOT);
        if (normalized.contains("sale")) return "sale";
        if (normalized.contains("new")) return "new";
        if (normalized.contains("shoe") || normalized.contains("sneaker") || normalized.contains("heel")) return "shoes";
        if (normalized.contains("dress")) return "dress";
        if (normalized.contains("jeans") || normalized.contains("denim")) return "jeans";
        if (normalized.contains("short")) return "short";
        if (normalized.contains("skirt")) return "skirt";
        if (normalized.contains("cardigan") || normalized.contains("sweater")
                || normalized.contains("knit") || normalized.contains("pullover")
                || normalized.contains("hoodie")) return "cardigan";
        return "cloth";
    }

    private String localProductImage(String prefix, int index) {
        String[] files = imageFiles(prefix);
        int safeIndex = Math.floorMod(index - 1, files.length);
        return "/images/products/" + files[safeIndex];
    }

    private String[] imageFiles(String prefix) {
        return switch (prefix) {
            case "cardigan" -> new String[] {
                    "cardigan1.jpg", "cardigan2.jpg", "cardigan3.jpg", "cardigan4.jpg",
                    "cardigan5.jpg", "cardigan6.jpg", "cardigan7.jpg"
            };
            case "dress" -> new String[] {
                    "dress1.jpg", "dress2.jpg", "dress3.jpg", "dress4.jpg", "dress6.jpg",
                    "dress7.jpg", "dress8.jpg", "dress9.jpg", "dress10.jpg"
            };
            case "jeans" -> new String[] {
                    "jeans1.jpg", "jeans2.jpg", "jeans3.jpg", "jeans6.jpg",
                    "jeans7.jpg", "jeans8.jpg", "jeans9.jpg"
            };
            case "new" -> new String[] {"new1.jpg", "new2.jpg", "new3.jpg"};
            case "sale" -> new String[] {"sale1.jpg", "sale2.jpg", "sale3.jpg"};
            case "shoes" -> new String[] {
                    "shoes1.jpg", "shoes2.jpg", "shoes3.jpg", "shoes4.jpg", "shoes5.jpg",
                    "shoes6.jpg", "shoes7.jpg", "shoes8.jpg", "shoes9.jpg", "shoes10.jpg"
            };
            case "short" -> new String[] {
                    "short1.jpg", "short2.jpg", "short3.jpg", "short4.jpg", "short5.jpg",
                    "short6.jpg", "short7.jpg", "short8.jpg", "short9.jpg"
            };
            case "skirt" -> new String[] {
                    "skirt1.jpg", "skirt2.jpg", "skirt3.jpg", "skirt4.jpg", "skirt5.jpg", "skirt6.jpg"
            };
            default -> new String[] {
                    "cloth1.jpg", "cloth2.jpg", "cloth3.jpg", "cloth4.jpg", "cloth5.jpg", "cloth6.jpg",
                    "cloth7.jpg", "cloth8.jpg", "cloth9.jpg", "cloth10.jpg", "cloth11.jpg", "cloth12.jpg"
            };
        };
    }

    private void createProductIfMissing(ProductSeed seed) {
        var existingProduct = productRepository.findBySlug(seed.slug());
        if (existingProduct.isPresent()) {
            updateExistingProduct(existingProduct.get(), seed);
            return;
        }

        Product product = Product.builder()
                .productName(seed.name())
                .brand(resolveBrand(seed.slug()))
                .slug(seed.slug())
                .sku(seed.sku())
                .productType(seed.type())
                .shortDescription(seed.shortDescription())
                .productDescription(seed.description())
                .image(seed.image())
                .galleryImages(buildGalleryImages(seed.image(), seed.slug()))
                .placeholder(seed.placeholder())
                .salePrice(new BigDecimal(seed.salePrice()))
                .comparePrice(seed.comparePrice() == null ? null : new BigDecimal(seed.comparePrice()))
                .quantity(seed.quantity())
                .rating(resolveRating(seed.slug()))
                .reviewCount(resolveReviewCount(seed.slug()))
                .colors(resolveColors(seed.slug()))
                .sizes("XS,S,M,L,XL")
                .published(true)
                .disableOutOfStock(false)
                .build();
        product.getTags().addAll(seed.tags());

        Product savedProduct = productRepository.save(product);
        ensureProductCategories(savedProduct, seed.categories());
    }

    private void updateExistingProduct(Product product, ProductSeed seed) {
        product.setImage(seed.image());
        product.setGalleryImages(buildGalleryImages(seed.image(), seed.slug()));
        product.setPlaceholder(seed.placeholder());
        product.setProductType(seed.type());
        product.setPublished(true);
        product.setDisableOutOfStock(false);
        product.getTags().addAll(seed.tags());
        Product savedProduct = productRepository.save(product);
        ensureProductCategories(savedProduct, seed.categories());
    }

    private void ensureProductCategories(Product product, List<Category> categories) {
        categories.forEach(category -> {
            if (productCategoryRepository.existsByProductIdAndCategoryId(product.getId(), category.getId())) {
                return;
            }
            productCategoryRepository.save(ProductCategory.builder()
                    .product(product)
                    .category(category)
                    .build());
        });
    }

    private record ProductSeed(
            String name,
            String slug,
            String sku,
            String type,
            String shortDescription,
            String description,
            String image,
            String placeholder,
            String salePrice,
            String comparePrice,
            Integer quantity,
            List<Tag> tags,
            List<Category> categories
    ) {
    }

}

