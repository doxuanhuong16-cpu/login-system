package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.AttributeValue;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AttributeValueRepository extends JpaRepository<AttributeValue, UUID> {
}

