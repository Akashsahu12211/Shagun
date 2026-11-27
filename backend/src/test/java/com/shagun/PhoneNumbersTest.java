package com.shagun;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.shagun.common.ApiException;
import com.shagun.common.PhoneNumbers;
import org.junit.jupiter.api.Test;

class PhoneNumbersTest {
    @Test
    void normalizesCommonFormats() {
        assertEquals("+919876543210", PhoneNumbers.normalize("9876543210"));
        assertEquals("+919876543210", PhoneNumbers.normalize("+91 98765 43210"));
        assertEquals("+919876543210", PhoneNumbers.normalize("919876543210"));
        assertEquals("+919876543210", PhoneNumbers.normalize("09876543210"));
    }

    @Test
    void rejectsInvalidNumbers() {
        assertThrows(ApiException.class, () -> PhoneNumbers.normalize("12345"));
        assertThrows(ApiException.class, () -> PhoneNumbers.normalize("5876543210"));
        assertThrows(ApiException.class, () -> PhoneNumbers.normalize(null));
    }
}
