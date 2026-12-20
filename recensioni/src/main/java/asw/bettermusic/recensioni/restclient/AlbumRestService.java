package asw.bettermusic.recensioni.restclient;

import asw.bettermusic.album.api.rest.AlbumResponse;
import asw.bettermusic.recensioni.domain.Album;
import asw.bettermusic.recensioni.domain.AlbumService;
import org.springframework.cloud.client.loadbalancer.LoadBalanced;
import org.springframework.stereotype.Service;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;

@Service
@ConditionalOnExpression("'${asw.recensioniseguiteservice.implementation}' matches '(?i)rest|RecensioniSeguiteServiceRestBasedImpl'")
public class AlbumRestService implements AlbumService {
    private final RestClient client;

    public AlbumRestService(@LoadBalanced RestClient.Builder builder) {
        this.client = builder.build();
    }

    @Override
    public Album getAlbumByTitoloAndArtista(String titolo, String artista) {
        try {
            AlbumResponse album = client.get()
                    .uri("http://album/cercaalbum?titolo={titolo}&artista={artista}", titolo, artista)
                    .retrieve().body(AlbumResponse.class);
            return new Album(album.getId(), album.getTitolo(), album.getArtista(), album.getGeneri());
        } catch (HttpClientErrorException.NotFound e) {
            return null;
        }
    }
}
