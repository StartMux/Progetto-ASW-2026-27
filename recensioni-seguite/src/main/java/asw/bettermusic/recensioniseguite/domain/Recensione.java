package asw.bettermusic.recensioniseguite.domain;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import lombok.*;

@Entity
@Data
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode(onlyExplicitlyIncluded = true)
public class Recensione implements Comparable<Recensione> {

    @Id
    @EqualsAndHashCode.Include
    private Long id;

    /* chi ha scritto la recensione */
    private String recensore;

    /* id dell'album oggetto della recensione */
    private Long albumId;

    /* sunto del testo della recensione */
    private String sunto;

    @Override
    public int compareTo(Recensione other) {
        return this.id.compareTo(other.id);
    }
}