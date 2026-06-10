package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Slideshow;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SlideshowRepository extends JpaRepository<Slideshow, UUID> {
}

