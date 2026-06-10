package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.VariantOption;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface VariantOptionRepository extends JpaRepository<VariantOption, UUID> {
}

