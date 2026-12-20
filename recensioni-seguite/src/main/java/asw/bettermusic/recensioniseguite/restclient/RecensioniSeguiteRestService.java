package asw.bettermusic.recensioniseguite.restclient;

import asw.bettermusic.album.api.rest.AlbumResponse;
import asw.bettermusic.connessioni.api.rest.ConnessioneResponse;
import asw.bettermusic.recensioni.api.rest.RecensioneBreveResponse;
import asw.bettermusic.recensioniseguite.domain.Recensione;
import asw.bettermusic.recensioniseguite.domain.RecensioniSeguiteService;
import org.springframework.cloud.client.loadbalancer.LoadBalanced;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;
import java.util.Collection;
import java.util.TreeSet;

@Service
@ConditionalOnExpression("'${asw.recensioniseguiteservice.implementation}' matches '(?i)rest|RecensioniSeguiteServiceRestBasedImpl'")
public class RecensioniSeguiteRestService implements RecensioniSeguiteService {
    private final RestClient client;

    public RecensioniSeguiteRestService(@LoadBalanced RestClient.Builder builder) {
        this.client = builder.build();
    }

    @Override
    public Collection<Recensione> getRecensioniSeguite(String utente) {
        var result = new TreeSet<Recensione>();
        var follows = client.get().uri("http://connessioni/connessioni/{utente}", utente)
                .retrieve().body(ConnessioneResponse[].class);
        for (var follow : follows) {
            String seguito = follow.getSeguito();
            switch (follow.getRuolo()) {
                case "RECENSORE" -> addReviews(result, "recensore", seguito);
                case "ARTISTA", "GENERE" -> {
                    String field = follow.getRuolo().equals("ARTISTA") ? "artista" : "genere";
                    var albums = client.get().uri("http://album/cercaalbum/" + field + "/{seguito}", seguito)
                            .retrieve().body(AlbumResponse[].class);
                    for (var album : albums) {
                        addReviews(result, "album", album.getId());
                    }
                }
            }
        }
        return result;
    }

    private void addReviews(Collection<Recensione> result, String field, Object value) {
        var reviews = client.get().uri("http://recensioni/cercarecensioni/" + field + "/{value}", value)
                .retrieve().body(RecensioneBreveResponse[].class);
        for (var review : reviews) {
            result.add(new Recensione(review.getId(), review.getRecensore(), review.getIdAlbum(), review.getSunto()));
        }
    }
}
