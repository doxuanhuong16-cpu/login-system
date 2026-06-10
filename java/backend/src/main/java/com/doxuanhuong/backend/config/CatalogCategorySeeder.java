package com.doxuanhuong.backend.config;

import com.doxuanhuong.backend.entity.Category;
import com.doxuanhuong.backend.repository.CategoryRepository;
import java.util.List;
import java.util.Locale;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class CatalogCategorySeeder {

    private final CategoryRepository categoryRepository;

    public SeededCategories seedCategories() {
        Category women = findOrCreateCategory(
                "Women",
                "Curated fashion for daily looks and special events.",
                categoryImage("women"),
                null,
                1
        );
        findOrCreateCategory(
                "Men",
                "Fashion essentials for men.",
                categoryImage("men"),
                null,
                2
        );
        findOrCreateCategory(
                "Kids",
                "Comfortable everyday styles for kids.",
                categoryImage("kids"),
                null,
                3
        );

        Category newCategory = findOrCreateCategory(
                "New",
                "Fresh arrivals for the season.",
                categoryImage("new"),
                women,
                1
        );
        Category clothes = findOrCreateCategory(
                "Clothes",
                "Relaxed streetwear and easy seasonal outfits.",
                categoryImage("clothes"),
                women,
                2
        );
        Category shoes = findOrCreateCategory(
                "Shoes",
                "Heels, sandals, sneakers, and daily shoes.",
                categoryImage("shoes"),
                women,
                3
        );
        Category accessories = findOrCreateCategory(
                "Accessories",
                "Jewelry, bags, and finishing touches.",
                categoryImage("accessories"),
                women,
                4
        );
        disableLegacyCategory("Street Clothes");

        Category dresses = findOrCreateCategory(
                "Dresses",
                "Soft silhouettes, evening dresses, and statement pieces.",
                categoryImage("dresses"),
                clothes,
                11
        );
        Category basics = findOrCreateCategory(
                "Basics",
                "Everyday essentials for simple layered outfits.",
                categoryImage("basics"),
                clothes,
                12
        );

        seedClothesChildren(clothes, dresses);
        Category tops = categoryRepository.findByCategoryNameIgnoreCase("Tops")
                .orElseThrow(() -> new RuntimeException("Tops category not found"));
        seedTopsFilterCategories(tops);
        seedCatalogFilterCategories();

        return new SeededCategories(women, newCategory, clothes, shoes, accessories, dresses, basics, tops);
    }

    public List<FilterCategoryGroup> catalogFilterGroups() {
        return List.of(
                new FilterCategoryGroup("Shirts & Blouses", List.of(
                        "Button shirts",
                        "Soft blouses",
                        "Satin blouses",
                        "Denim shirts"
                )),
                new FilterCategoryGroup("Cardigans & Sweaters", List.of(
                        "Cardigans",
                        "Pullovers",
                        "Sweaters",
                        "Hoodies"
                )),
                new FilterCategoryGroup("Knitwear", List.of(
                        "Knit tops",
                        "Knit dresses",
                        "Knit cardigans",
                        "Knit sets"
                )),
                new FilterCategoryGroup("Blazers", List.of(
                        "Long blazers",
                        "Cropped blazers",
                        "Suit blazers",
                        "Casual blazers"
                )),
                new FilterCategoryGroup("Outerwear", List.of(
                        "Jackets",
                        "Coats",
                        "Trench coats",
                        "Vests"
                )),
                new FilterCategoryGroup("Pants", List.of(
                        "Wide leg pants",
                        "Trousers",
                        "Joggers",
                        "Cargo pants"
                )),
                new FilterCategoryGroup("Jeans", List.of(
                        "Skinny jeans",
                        "Straight jeans",
                        "Mom jeans",
                        "Wide jeans"
                )),
                new FilterCategoryGroup("Shorts", List.of(
                        "Denim shorts",
                        "Tailored shorts",
                        "Linen shorts",
                        "Sport shorts"
                )),
                new FilterCategoryGroup("Skirts", List.of(
                        "Mini skirts",
                        "Midi skirts",
                        "Pleated skirts",
                        "Denim skirts"
                )),
                new FilterCategoryGroup("Dresses", List.of(
                        "Short dresses",
                        "Maxi dresses",
                        "Evening dresses",
                        "Casual dresses"
                )),
                new FilterCategoryGroup("Basics", List.of(
                        "Basic tees",
                        "Tank tops",
                        "Long sleeves",
                        "Essential tops"
                ))
        );
    }

    private void seedTopsFilterCategories(Category tops) {
        findOrCreateCategory("T-shirts", "Casual tees and everyday tops.", categoryImage("t-shirts"), tops, 1);
        findOrCreateCategory("Crop tops", "Cropped silhouettes for fresh outfits.", categoryImage("crop-tops"), tops, 2);
        findOrCreateCategory("Sleeveless", "Sleeveless tops for warm days.", categoryImage("sleeveless"), tops, 3);
        findOrCreateCategory("Shirts", "Shirts and polished upperwear.", categoryImage("shirts"), tops, 4);
    }

    private void seedCatalogFilterCategories() {
        catalogFilterGroups().forEach(group -> {
            Category parent = categoryRepository.findByCategoryNameIgnoreCase(group.parentName())
                    .orElseThrow(() -> new RuntimeException(group.parentName() + " category not found"));

            for (int index = 0; index < group.childNames().size(); index++) {
                String childName = group.childNames().get(index);
                findOrCreateCategory(
                        childName,
                        "Curated " + childName.toLowerCase(Locale.ROOT) + " for daily outfits.",
                        categoryImage(toSlug(childName)),
                        parent,
                        index + 1
                );
            }
        });
    }

    private void seedClothesChildren(Category clothes, Category dresses) {
        findOrCreateCategory("Tops", "Tops and everyday upperwear.", categoryImage("tops"), clothes, 1);
        findOrCreateCategory("Shirts & Blouses", "Shirts, blouses, and soft tailoring.", categoryImage("shirts-and-blouses"), clothes, 2);
        findOrCreateCategory("Cardigans & Sweaters", "Warm layers and knit cardigans.", categoryImage("cardigans-and-sweaters"), clothes, 3);
        findOrCreateCategory("Knitwear", "Comfortable knitwear for layered outfits.", categoryImage("knitwear"), clothes, 4);
        findOrCreateCategory("Blazers", "Blazers for polished looks.", categoryImage("blazers"), clothes, 5);
        findOrCreateCategory("Outerwear", "Jackets, coats, and outdoor layers.", categoryImage("outerwear"), clothes, 6);
        findOrCreateCategory("Pants", "Pants for daily styling.", categoryImage("pants"), clothes, 7);
        findOrCreateCategory("Jeans", "Denim jeans and casual fits.", categoryImage("jeans"), clothes, 8);
        findOrCreateCategory("Shorts", "Shorts for warm days.", categoryImage("shorts"), clothes, 9);
        findOrCreateCategory("Skirts", "Skirts for casual and dressy outfits.", categoryImage("skirts"), clothes, 10);
        dresses.setSortOrder(11);
        categoryRepository.save(dresses);
    }

    private Category findOrCreateCategory(
            String name,
            String description,
            String image,
            Category parent,
            Integer sortOrder
    ) {
        Category category = categoryRepository.findByCategoryNameIgnoreCase(name)
                .orElseGet(() -> Category.builder()
                        .categoryName(name)
                        .placeholder("bg:#ececec")
                        .active(true)
                        .build());

        category.setCategoryDescription(description);
        if (image != null) {
            category.setImage(image);
        }
        category.setParent(parent);
        category.setSortOrder(sortOrder);
        category.setActive(true);

        return categoryRepository.save(category);
    }

    private void disableLegacyCategory(String name) {
        categoryRepository.findByCategoryNameIgnoreCase(name).ifPresent(category -> {
            category.setActive(false);
            categoryRepository.save(category);
        });
    }

    private String categoryImage(String categorySlug) {
        return localProductImage(imagePrefixForCategory(categorySlug), 1);
    }

    private String imagePrefixForCategory(String categorySlug) {
        return switch (categorySlug) {
            case "shoes" -> "shoes";
            case "dresses", "short-dresses", "maxi-dresses", "evening-dresses", "casual-dresses" ->
                    "dress";
            case "jeans", "skinny-jeans", "straight-jeans", "mom-jeans", "wide-jeans" ->
                    "jeans";
            case "skirts", "mini-skirts", "midi-skirts", "pleated-skirts", "denim-skirts" ->
                    "skirt";
            case "shorts", "denim-shorts", "tailored-shorts", "linen-shorts", "sport-shorts" ->
                    "short";
            case "cardigans-and-sweaters", "cardigans", "pullovers", "sweaters", "hoodies",
                    "knitwear", "knit-tops", "knit-dresses", "knit-cardigans", "knit-sets" ->
                    "cardigan";
            case "new" -> "new";
            default -> "cloth";
        };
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

    private String toSlug(String value) {
        return value.toLowerCase(Locale.ROOT)
                .replace("&", "and")
                .replaceAll("[^a-z0-9]+", "-")
                .replaceAll("(^-|-$)", "");
    }

    public record SeededCategories(
            Category women,
            Category newCategory,
            Category clothes,
            Category shoes,
            Category accessories,
            Category dresses,
            Category basics,
            Category tops
    ) {
    }

    public record FilterCategoryGroup(
            String parentName,
            List<String> childNames
    ) {
    }
}

