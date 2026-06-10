package com.doxuanhuong.backend.repository;

import com.doxuanhuong.backend.entity.Customer;
import com.doxuanhuong.backend.entity.CustomerAddress;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CustomerAddressRepository extends JpaRepository<CustomerAddress, UUID> {

    List<CustomerAddress> findByCustomerOrderByDefaultAddressDescCreatedAtAsc(Customer customer);

    Optional<CustomerAddress> findByCustomerAndId(Customer customer, UUID id);

    boolean existsByCustomer(Customer customer);
}

