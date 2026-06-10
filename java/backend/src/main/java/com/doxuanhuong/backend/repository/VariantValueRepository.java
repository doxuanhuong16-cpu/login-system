package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.VariantValue;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface VariantValueRepository extends JpaRepository<VariantValue, UUID> {
}

