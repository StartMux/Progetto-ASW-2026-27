package asw.bettermusic.recensioniseguite.domain;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import lombok.*;

/* Connessione tra un utente e un seguito (con un ruolo). */
@Entity // <--- Trasforma la classe in tabella PostgreSQL
@Data
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode(onlyExplicitlyIncluded = true)
public class Connessione {

    /*
     * id della connessione.
     * Usiamo lo stesso ID generato dal servizio connessioni originale.
     */
    @Id
    @EqualsAndHashCode.Include
    private Long id;

    /* utente che segue */
    private String utente;

    /* chi o cosa è seguito (artista, recensore, genere) */
    private String seguito;

    /* ruolo del seguito: ARTISTA, RECENSORE, GENERE */
    private String ruolo;
}