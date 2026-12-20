package asw.bettermusic.recensioniseguite.restclient;

import org.springframework.cloud.client.loadbalancer.LoadBalanced;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.client.RestClient;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;

@Configuration
@ConditionalOnExpression("'${asw.recensioniseguiteservice.implementation}' matches '(?i)rest|RecensioniSeguiteServiceRestBasedImpl'")
public class RestClientConfiguration {
    @Bean
    @LoadBalanced
    public RestClient.Builder discoveryClientBuilder() {
        return RestClient.builder();
    }
}
