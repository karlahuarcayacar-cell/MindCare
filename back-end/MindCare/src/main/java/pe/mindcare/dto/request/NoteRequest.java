package pe.mindcare.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class NoteRequest {

    @NotBlank(message = "El texto de la nota es obligatorio.")
    @Size(max = 2000, message = "La nota no debe superar los 2000 caracteres.")
    private String text;
}
