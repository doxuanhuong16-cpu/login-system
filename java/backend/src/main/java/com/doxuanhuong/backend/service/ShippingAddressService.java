package com.doxuanhuong.backend.service;

import com.doxuanhuong.backend.controller.ShippingAddressRequest;
import com.doxuanhuong.backend.controller.ShippingAddressResponse;
import com.doxuanhuong.backend.entity.Country;
import com.doxuanhuong.backend.entity.Customer;
import com.doxuanhuong.backend.entity.CustomerAddress;
import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.repository.CountryRepository;
import com.doxuanhuong.backend.repository.CustomerAddressRepository;
import com.doxuanhuong.backend.repository.CustomerRepository;
import com.doxuanhuong.backend.repository.UserRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ShippingAddressService {

    private final CustomerAddressRepository customerAddressRepository;
    private final CustomerRepository customerRepository;
    private final CountryRepository countryRepository;
    private final UserRepository userRepository;

    @Transactional
    public List<ShippingAddressResponse> findShippingAddresses(Authentication authentication) {
        Customer customer = currentCustomer(authentication);
        seedAddressesIfEmpty(customer);
        return customerAddressRepository.findByCustomerOrderByDefaultAddressDescCreatedAtAsc(customer).stream()
                .map(ShippingAddressResponse::from)
                .toList();
    }

    @Transactional
    public ShippingAddressResponse addShippingAddress(
            ShippingAddressRequest request,
            Authentication authentication
    ) {
        Customer customer = currentCustomer(authentication);
        boolean makeDefault = Boolean.TRUE.equals(request.defaultShippingAddress());
        if (makeDefault) {
            clearDefaultAddress(customer);
        }

        CustomerAddress address = CustomerAddress.builder()
                .customer(customer)
                .recipientName(firstNonBlank(request.fullName(), request.recipientName(), customerName(customer)))
                .addressLine1(firstNonBlank(request.street(), request.address(), request.addressLine1(), "3 Newbridge Court"))
                .city(firstNonBlank(request.city(), "Chino Hills"))
                .state(firstNonBlank(request.state(), request.province(), "California"))
                .postalCode(firstNonBlank(request.postalCode(), request.zip(), "91709"))
                .country(country(firstNonBlank(request.country(), "United States")))
                .defaultAddress(makeDefault)
                .build();

        return ShippingAddressResponse.from(customerAddressRepository.save(address));
    }

    @Transactional
    public ShippingAddressResponse updateShippingAddress(
            UUID addressId,
            ShippingAddressRequest request,
            Authentication authentication
    ) {
        Customer customer = currentCustomer(authentication);
        CustomerAddress address = customerAddressRepository.findByCustomerAndId(customer, addressId)
                .orElseThrow(() -> new RuntimeException("Shipping address not found"));

        boolean makeDefault = Boolean.TRUE.equals(request.defaultShippingAddress());
        if (makeDefault && !Boolean.TRUE.equals(address.getDefaultAddress())) {
            clearDefaultAddress(customer);
        }

        address.setRecipientName(firstNonBlank(request.fullName(), request.recipientName(), customerName(customer)));
        address.setAddressLine1(firstNonBlank(request.street(), request.address(), request.addressLine1(), "3 Newbridge Court"));
        address.setCity(firstNonBlank(request.city(), "Chino Hills"));
        address.setState(firstNonBlank(request.state(), request.province(), "California"));
        address.setPostalCode(firstNonBlank(request.postalCode(), request.zip(), "91709"));
        address.setCountry(country(firstNonBlank(request.country(), "United States")));
        address.setDefaultAddress(makeDefault || Boolean.TRUE.equals(address.getDefaultAddress()));

        return ShippingAddressResponse.from(customerAddressRepository.save(address));
    }

    private void seedAddressesIfEmpty(Customer customer) {
        if (customerAddressRepository.existsByCustomer(customer)) {
            return;
        }

        Country country = country("United States");
        customerAddressRepository.save(CustomerAddress.builder()
                .customer(customer)
                .recipientName("Jane Doe")
                .addressLine1("3 Newbridge Court")
                .city("Chino Hills")
                .state("CA")
                .postalCode("91709")
                .country(country)
                .defaultAddress(true)
                .build());
        customerAddressRepository.save(CustomerAddress.builder()
                .customer(customer)
                .recipientName("John Doe")
                .addressLine1("3 Newbridge Court")
                .city("Chino Hills")
                .state("CA")
                .postalCode("91709")
                .country(country)
                .defaultAddress(false)
                .build());
        customerAddressRepository.save(CustomerAddress.builder()
                .customer(customer)
                .recipientName("John Doe")
                .addressLine1("51 Riverside")
                .city("Chino Hills")
                .state("CA")
                .postalCode("91709")
                .country(country)
                .defaultAddress(false)
                .build());
    }

    private void clearDefaultAddress(Customer customer) {
        customerAddressRepository.findByCustomerOrderByDefaultAddressDescCreatedAtAsc(customer)
                .forEach(address -> {
                    if (Boolean.TRUE.equals(address.getDefaultAddress())) {
                        address.setDefaultAddress(false);
                    }
                });
    }

    private Customer currentCustomer(Authentication authentication) {
        String email = currentEmail(authentication);
        return customerRepository.findByEmailIgnoreCase(email)
                .orElseGet(() -> createCustomer(email));
    }

    private Customer createCustomer(String email) {
        User user = userRepository.findByEmailIgnoreCase(email).orElse(null);
        String[] names = splitName(user == null ? "" : user.getFullName());
        return customerRepository.save(Customer.builder()
                .firstName(names[0])
                .lastName(names[1])
                .email(email)
                .active(true)
                .build());
    }

    private String currentEmail(Authentication authentication) {
        if (authentication == null || authentication.getName() == null || authentication.getName().isBlank()) {
            throw new RuntimeException("Authentication is required");
        }
        return authentication.getName();
    }

    private Country country(String countryName) {
        return countryRepository.findByCountryNameIgnoreCase(countryName)
                .orElseGet(() -> countryRepository.save(Country.builder()
                        .countryName(countryName)
                        .isoCode("US")
                        .active(true)
                        .build()));
    }

    private String customerName(Customer customer) {
        return (customer.getFirstName() + " " + customer.getLastName()).trim();
    }

    private String[] splitName(String fullName) {
        if (fullName == null || fullName.isBlank()) {
            return new String[]{"Customer", "Account"};
        }
        String trimmed = fullName.trim();
        int spaceIndex = trimmed.lastIndexOf(' ');
        if (spaceIndex < 0) {
            return new String[]{trimmed, "Account"};
        }
        return new String[]{trimmed.substring(0, spaceIndex), trimmed.substring(spaceIndex + 1)};
    }

    private String firstNonBlank(String... values) {
        for (String value : values) {
            if (value != null && !value.isBlank()) {
                return value.trim();
            }
        }
        return "";
    }
}
