package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.ProductTag;
import com.doxuanhuong.backend.entity.ProductTagId;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProductTagRepository extends JpaRepository<ProductTag, ProductTagId> {
}

