package asw.bettermusic.recensioniseguite.domain;

import org.springframework.stereotype.Service;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;

import java.util.Collection;

@Service
@ConditionalOnExpression("'${asw.recensioniseguiteservice.implementation}' matches '(?i)kafka|RecensioniSeguiteServiceEventBasedImpl'")
public class RecensioniSeguiteServiceImpl implements RecensioniSeguiteService {
    private final RecensioneRepository recensioni;

    public RecensioniSeguiteServiceImpl(RecensioneRepository recensioni) {
        this.recensioni = recensioni;
    }

    @Override
    public Collection<Recensione> getRecensioniSeguite(String utente) {
        return recensioni.findSeguite(utente);
    }
}
