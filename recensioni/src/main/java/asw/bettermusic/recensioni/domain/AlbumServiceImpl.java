package asw.bettermusic.recensioni.domain;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;

@Service
@ConditionalOnExpression("'${asw.recensioniseguiteservice.implementation}' matches '(?i)kafka|RecensioniSeguiteServiceEventBasedImpl'")
@RequiredArgsConstructor
public class AlbumServiceImpl implements AlbumService {

    private final AlbumRepository albumRepository;

    @Override
    public Album getAlbumByTitoloAndArtista(String titoloAlbum, String artistaAlbum) {
        return albumRepository.findByTitoloAndArtista(titoloAlbum, artistaAlbum).orElse(null);
    }
}
