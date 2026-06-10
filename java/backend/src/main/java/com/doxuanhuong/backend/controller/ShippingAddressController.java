package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.service.ShippingAddressService;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/shipping-addresses")
@RequiredArgsConstructor
public class ShippingAddressController {

    private final ShippingAddressService shippingAddressService;

    @GetMapping
    public List<ShippingAddressResponse> findShippingAddresses(Authentication authentication) {
        return shippingAddressService.findShippingAddresses(authentication);
    }

    @PostMapping
    public ShippingAddressResponse addShippingAddress(
            @RequestBody ShippingAddressRequest request,
            Authentication authentication
    ) {
        return shippingAddressService.addShippingAddress(request, authentication);
    }

    @PutMapping("/{addressId}")
    public ShippingAddressResponse updateShippingAddress(
            @PathVariable UUID addressId,
            @RequestBody ShippingAddressRequest request,
            Authentication authentication
    ) {
        return shippingAddressService.updateShippingAddress(addressId, request, authentication);
    }
}
