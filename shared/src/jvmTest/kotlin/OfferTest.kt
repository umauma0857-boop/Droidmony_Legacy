package droidmony

import kotlin.test.*

/** Known firmware offers: HarmonyOS 7 stays first, and a package is named by model and version together. */
class OfferTest {
    @Test fun versions() {
        assertEquals("7.0.0.107", Pack("HBN-AL00", "20700107", 0, 0, 0).version)
        assertEquals("6.0.0.107", Pack("HBN-AL00", "20600107", 0, 0, 0).version)
        assertEquals("6.1.0.130", Pack("HAD-W24", "20610130", 0, 0, 0).version)
        assertEquals("7.0.0.105", Pack("HAD-W24", "20700105", 0, 0, 0).version)
    }

    @Test fun match() {
        assertEquals("pura70-7.0.0.107", Firmware.match("HBN-AL00;HBN-AL10;HBN-AL80", "7.0.0.107")?.id)
        assertEquals("pura70-6.0.0.107", Firmware.match("HBN-AL10", "6.0.0.107")?.id)
        assertEquals("matebook-7.0.0.105", Firmware.match("HAD-W24", "7.0.0.105")?.id)
        assertEquals("matebook-6.1.0.130", Firmware.match("HAD-W24", "6.1.0.130")?.id)
        assertNull(Firmware.match("HBN-AL10", "6.1.0.117"))
        assertNull(Firmware.match("ALN-AL00", "7.0.0.107"))
        assertEquals("phone", Firmware.offers.first { it.kind == "phone" }.kind)
        assertEquals("pura70-7.0.0.107", Firmware.offers.first { it.kind == "phone" }.id)
        assertEquals("matebook-7.0.0.105", Firmware.offers.first { it.kind == "pc" }.id)
        assertEquals(4, Firmware.offers.size)
        assertEquals(Firmware.offers.map { it.id }.toSet().size, Firmware.offers.size)
        assertEquals(Firmware.offers.map { it.url }.toSet().size, Firmware.offers.size)
        for (o in Firmware.offers) {
            assertTrue(NetSource.good(o.url), o.url)
            assertTrue(o.size > Firmware.MIN_PACKAGE_BYTES, o.id)
            assertEquals(o.id, Firmware.match(o.model.substringBefore(';'), o.version.substringBefore(' '))?.id)
        }
    }

    @Test fun cache() {
        assertEquals("Droidmony_pura70-7.0.0.107_update_full_base.zip", Firmware.cacheName(Firmware.offers.first { it.id == "pura70-7.0.0.107" }, null, ""))
        assertEquals("Droidmony_pura70-6.0.0.107_update_full_base.zip", Firmware.cacheName(Firmware.offers.first { it.id == "pura70-6.0.0.107" }, null, ""))
        assertEquals("Droidmony_matebook-6.1.0.130_update_full_base.zip", Firmware.cacheName(Firmware.offers.first { it.id == "matebook-6.1.0.130" }, null, ""))
        val six = Pack("HBN-AL00;HBN-AL10;HBN-AL80", "20600107", 0, 0, 0)
        assertEquals("pura70-6.0.0.107", six.offer?.id)
        val seven = Pack("HBN-AL00", "20700107", 0, 0, 0)
        assertEquals("pura70-7.0.0.107", seven.offer?.id)
    }
}
