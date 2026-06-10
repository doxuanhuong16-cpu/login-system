package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Country;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CountryRepository extends JpaRepository<Country, UUID> {

    Optional<Country> findByCountryNameIgnoreCase(String countryName);
}

