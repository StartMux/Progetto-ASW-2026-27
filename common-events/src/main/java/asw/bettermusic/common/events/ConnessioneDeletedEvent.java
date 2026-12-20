package asw.bettermusic.common.events;

import java.io.Serializable;

/**
 * Evento pubblicato quando viene effetturato un unfollow.
 */
public record ConnessioneDeletedEvent(
        Long id,
        String utente,
        String seguito,
        String ruolo) implements Serializable {

    private static final long serialVersionUID = 1L;
}
