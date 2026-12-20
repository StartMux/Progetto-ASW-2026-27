package asw.bettermusic.recensioniseguite.domain;

import jakarta.persistence.CollectionTable;
import jakarta.persistence.Column;
import jakarta.persistence.ElementCollection;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import java.util.Set;
import lombok.*;

@Entity
@Data
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode(onlyExplicitlyIncluded = true)
public class Album {
    @Id
    @EqualsAndHashCode.Include
    private Long id;

    private String titolo;
    private String artista;

    @ElementCollection
    @CollectionTable(name = "album_generi", joinColumns = @JoinColumn(name = "album_id"))
    @Column(name = "genere")
    private Set<String> generi;
}
