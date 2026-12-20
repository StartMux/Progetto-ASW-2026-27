package asw.bettermusic.recensioniseguite.rest;

import asw.bettermusic.recensioniseguite.domain.*;
import asw.bettermusic.recensioniseguite.api.rest.*; // Assicurati che questo import esista

import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.beans.factory.annotation.Autowired;

import java.time.Instant;
import java.time.Duration;
import java.util.*;
import java.util.stream.*;
import java.util.logging.Logger;

@RestController
public class RecensioniSeguiteController {

    private final Logger logger = Logger.getLogger(this.getClass().toString());

    @Autowired

    private RecensioniSeguiteService recensioniSeguiteService;

    /* Trova le recensioni seguite da un utente. */
    @GetMapping("/recensioniseguite/{utente}")
    public Collection<RecensioneSeguitaResponse> getRecensioniSeguite(@PathVariable String utente) {
        Instant start = Instant.now();
        logger.info("REST CALL: getRecensioniSeguite " + utente);

        Collection<Recensione> recensioni = recensioniSeguiteService.getRecensioniSeguite(utente);

        Collection<RecensioneSeguitaResponse> response = toRecensioniSeguiteResponse(recensioni);

        Duration duration = Duration.between(start, Instant.now());
        logger.info("getRecensioniSeguite " + utente
                + " --> trovate " + recensioni.size() + " recensioni in " + duration.toMillis() + " ms"
                + " --> " + response);
        return response;
    }

    /* Converte una recensione (Entity) in una risposta API. */
    private RecensioneSeguitaResponse toRecensioneSeguitaResponse(Recensione recensione) {
        RecensioneSeguitaResponse response = null;
        if (recensione != null) {

            response = new RecensioneSeguitaResponse(
                    recensione.getId(),
                    recensione.getRecensore(),
                    recensione.getAlbumId(),
                    recensione.getSunto());
        }
        return response;
    }

    /* Converte una collezione. */
    private Collection<RecensioneSeguitaResponse> toRecensioniSeguiteResponse(Collection<Recensione> recensioni) {
        return recensioni
                .stream()
                .map(this::toRecensioneSeguitaResponse)
                .collect(Collectors.toList());
    }
}