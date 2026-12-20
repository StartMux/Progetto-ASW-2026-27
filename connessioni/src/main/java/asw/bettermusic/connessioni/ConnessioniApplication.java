package asw.bettermusic.connessioni;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import asw.bettermusic.eventoutbox.KafkaOutbox;
import org.springframework.context.annotation.Import;

@SpringBootApplication
@Import(KafkaOutbox.class)
public class ConnessioniApplication {

	public static void main(String[] args) {
		SpringApplication.run(ConnessioniApplication.class, args);
	}
}
