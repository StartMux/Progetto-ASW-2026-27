package asw.bettermusic.common.events;

import java.io.Serializable;

/**
 * Evento pubblicato quando viene effettuato un follow.
 */
public record ConnessioneCreatedEvent(
        Long id,
        String utente,
        String seguito,
        String ruolo) implements Serializable {

    private static final long serialVersionUID = 1L;
}
