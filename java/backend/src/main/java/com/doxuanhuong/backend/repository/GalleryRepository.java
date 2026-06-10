package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Gallery;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface GalleryRepository extends JpaRepository<Gallery, UUID> {
}

