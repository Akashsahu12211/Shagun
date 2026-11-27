package com.shagun;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.shagun.event.EventCodeGenerator;
import org.junit.jupiter.api.Test;

class EventCodeGeneratorTest {
    @Test
    void slugifiesTitles() {
        assertEquals("rahul-priya-s-wedding", EventCodeGenerator.slug("Rahul & Priya's Wedding"));
        assertEquals("event", EventCodeGenerator.slug("राहुल"));
    }

    @Test
    void generatesUniqueCodes() {
        String code = EventCodeGenerator.generate("Rahul & Priya", c -> false);
        assertTrue(code.matches("rahul-priya-[a-z2-9]{4}"));
    }
}
