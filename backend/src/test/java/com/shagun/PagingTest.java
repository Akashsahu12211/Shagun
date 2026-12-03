package com.shagun;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.shagun.common.Paging;
import java.util.List;
import org.junit.jupiter.api.Test;

class PagingTest {
    @Test
    void sizeIsDefaultedAndCapped() {
        assertEquals(50, Paging.size(0));
        assertEquals(50, Paging.size(-5));
        assertEquals(10, Paging.size(10));
        assertEquals(100, Paging.size(100000));
    }

    @Test
    void sliceReturnsRequestedPage() {
        List<Integer> all = List.of(1, 2, 3, 4, 5);
        assertEquals(List.of(1, 2), Paging.slice(all, 0, 2));
        assertEquals(List.of(3, 4), Paging.slice(all, 1, 2));
        assertEquals(List.of(5), Paging.slice(all, 2, 2));
        assertTrue(Paging.slice(all, 3, 2).isEmpty());
    }
}
