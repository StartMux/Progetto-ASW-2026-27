package asw.bettermusic.common.events;

import java.io.Serializable;

/**
 * Evento pubblicato quando viene creata una nuova recensione.
 */
public record RecensioneCreatedEvent(
        Long id,
        String recensore,
        Long albumId,
        String titoloAlbum,
        String artistaAlbum,
        String sunto) implements Serializable {

    private static final long serialVersionUID = 1L;
}
