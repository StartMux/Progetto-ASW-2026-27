package asw.bettermusic.common.events;

import java.io.Serializable;
import java.util.Set;

/**
 * Evento pubblicato quando viene creato un nuovo album.
 */
public record AlbumCreatedEvent(
        Long id,
        String titolo,
        String artista,
        Set<String> generi) implements Serializable {

    private static final long serialVersionUID = 1L;
}
