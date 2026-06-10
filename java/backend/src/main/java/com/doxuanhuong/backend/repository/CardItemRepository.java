package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.CardItem;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CardItemRepository extends JpaRepository<CardItem, UUID> {
}

