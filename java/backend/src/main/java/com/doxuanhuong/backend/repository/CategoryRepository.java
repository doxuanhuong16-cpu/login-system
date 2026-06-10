package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Category;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CategoryRepository extends JpaRepository<Category, UUID> {

    List<Category> findByParentIsNull();

    List<Category> findByParentId(UUID parentId);

    Optional<Category> findByCategoryNameIgnoreCase(String categoryName);
}

