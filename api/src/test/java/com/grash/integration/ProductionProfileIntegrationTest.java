package com.grash.integration;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.grash.integration.support.TestApi;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.core.env.Environment;
import org.springframework.core.io.ClassPathResource;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

/**
 * P-03: the application starts with the prod profile, which does not turn off the API documentation (D-4).
 */
@AutoConfigureMockMvc
@ActiveProfiles({"test", "prod"})
class ProductionProfileIntegrationTest extends AbstractIntegrationTest {

    private final Environment environment;
    private final TestApi api;

    @Autowired
    ProductionProfileIntegrationTest(Environment environment, MockMvc mockMvc, ObjectMapper objectMapper) {
        this.environment = environment;
        this.api = new TestApi(mockMvc, objectMapper);
    }

    @Test
    void prodProfile_isActive_andHasItsConfigurationFile() {
        assertArrayEquals(new String[]{"test", "prod"}, environment.getActiveProfiles());
        assertTrue(new ClassPathResource("application-prod.yml").exists());
    }

    @Test
    void apiDocumentation_stillResponds_withProdProfile() {
        assertEquals(200, api.call(get("/v3/api-docs"), null).status());
        assertEquals(200, api.call(get("/swagger-ui/index.html"), null).status());
    }
}
