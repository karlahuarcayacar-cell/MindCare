
import UIKit

final class HomeViewController: UIViewController {

    // MARK: - Variables

    private var starButtons: [UIButton] = []
    private let moodFaceView = MoodFaceView()
    private let moodDescriptionLabel = UILabel()

    private let faces = [
        "Muy mal",
        "Mal",
        "Regular",
        "Bien",
        "¡Muy bien!"
    ]

    private var selectedRating = 0

    // MARK: - Ciclo de vida

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .systemBackground
        navigationItem.hidesBackButton = true

        setupUI()
        updateMood(rating: 3, animated: false)
    }

    // MARK: - Interfaz

    private func setupUI() {

        let name = StorageService.shared.loadUser()?.name ?? ""

        // Saludo

        let greeting = UILabel()
        greeting.text = "¡Hola \(name)!"
        greeting.font = .systemFont(ofSize: 30, weight: .bold)
        greeting.textAlignment = .center

        // Pregunta

        let question = UILabel()
        question.text = "¿Cómo te sientes hoy?"
        question.font = .systemFont(ofSize: 17)
        question.textColor = .secondaryLabel
        question.textAlignment = .center

        // Estrellas

        let starsStack = UIStackView()
        starsStack.axis = .horizontal
        starsStack.spacing = 8
        starsStack.distribution = .fillEqually

        for i in 1...5 {

            let button = UIButton(type: .system)

            button.setImage(
                UIImage(systemName: "star"),
                for: .normal
            )

            button.tintColor = .systemYellow
            button.tag = i

            button.accessibilityLabel = "Valoración \(i) de 5 estrellas"

            button.addTarget(
                self,
                action: #selector(starTapped(_:)),
                for: .touchUpInside
            )

            starButtons.append(button)
            starsStack.addArrangedSubview(button)
        }

        // Carita

        moodFaceView.translatesAutoresizingMaskIntoConstraints = false

        // Descripción

        moodDescriptionLabel.font = .systemFont(
            ofSize: 17,
            weight: .semibold
        )

        moodDescriptionLabel.textAlignment = .center
        moodDescriptionLabel.textColor = .secondaryLabel

        // Botones principales

        let buttons = UIStackView(arrangedSubviews: [

            makeButton(
                "Ejercicios de respiración",
                "wind",
                #selector(openExercises)
            ),

            makeButton(
                "Hablar con Gemini",
                "bubble.left.and.bubble.right",
                #selector(openChat)
            ),

            makeButton(
                "Ayuda urgente (línea de salud mental 113)",
                "phone.fill",
                #selector(openEmergency),
                color: .systemRed
            ),

            makeButton(
                "Ver más",
                "ellipsis.circle",
                #selector(openMore)
            )
        ])

        buttons.axis = .vertical
        buttons.spacing = 12

        // Contenedor principal

        let main = UIStackView(arrangedSubviews: [
            greeting,
            question,
            starsStack,
            moodFaceView,
            moodDescriptionLabel,
            buttons
        ])

        main.axis = .vertical
        main.spacing = 18
        main.alignment = .fill
        main.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(main)

        NSLayoutConstraint.activate([

            main.centerYAnchor.constraint(
                equalTo: view.centerYAnchor
            ),

            main.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 24
            ),

            main.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -24
            ),

            starsStack.heightAnchor.constraint(
                equalToConstant: 44
            ),

            moodFaceView.heightAnchor.constraint(
                equalToConstant: 100
            ),

            moodFaceView.widthAnchor.constraint(
                equalToConstant: 100
            )
        ])
    }

    // MARK: - Crear botones

    private func makeButton(
        _ title: String,
        _ icon: String,
        _ action: Selector,
        color: UIColor = .systemTeal
    ) -> UIButton {

        var config = UIButton.Configuration.filled()

        config.title = title
        config.image = UIImage(systemName: icon)
        config.imagePadding = 8
        config.baseBackgroundColor = color
        config.titleLineBreakMode = .byWordWrapping

        let button = UIButton(configuration: config)

        button.addTarget(
            self,
            action: action,
            for: .touchUpInside
        )

        return button
    }

    // MARK: - Selección de estrellas

    @objc private func starTapped(_ sender: UIButton) {

        let rating = sender.tag

        print("ESTRELLA SELECCIONADA: \(rating)")

        selectedRating = rating

        // Actualizar estrellas

        for button in starButtons {

            let imageName = button.tag <= rating
                ? "star.fill"
                : "star"

            button.setImage(
                UIImage(systemName: imageName),
                for: .normal
            )
        }

        // Actualizar carita

        updateMood(rating: rating, animated: true)

        APIService.shared.createMood(rating: rating, note: nil) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success:
                if rating <= 2 {
                    self.presentSupportOptions()
                }
            case .failure(let error):
                self.presentAPIError(error)
            }
        }
    }

    private func presentSupportOptions() {

        let alert = UIAlertController(
            title: "Lamento que no estés pasando un buen momento",
            message: "Si quieres, puedes probar un ejercicio de respiración o conversar sobre lo que sientes.",
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "Ejercicio", style: .default) { _ in
                self.openExercises()
            }
        )

        alert.addAction(
            UIAlertAction(title: "Hablar con Gemini", style: .default) { _ in
                self.openChat()
            }
        )

        alert.addAction(
            UIAlertAction(title: "Ahora no", style: .cancel)
        )

        present(alert, animated: true)
    }

    // MARK: - Actualizar expresión

    private func updateMood(
        rating: Int,
        animated: Bool
    ) {

        let descriptions = [
            "Hoy parece ser un día difícil",
            "No ha sido un día sencillo",
            "Un día normal",
            "Parece que hoy estás bien",
            "¡Qué bueno que te sientas así!"
        ]

        let validRating = min(max(rating, 1), 5)

        if animated {

            UIView.transition(
                with: moodFaceView,
                duration: 0.25,
                options: .transitionCrossDissolve
            ) {

                self.moodFaceView.rating = validRating
                self.moodFaceView.setNeedsDisplay()
            }

            UIView.transition(
                with: moodDescriptionLabel,
                duration: 0.25,
                options: .transitionCrossDissolve
            ) {

                self.moodDescriptionLabel.text =
                    descriptions[validRating - 1]
            }

            UIView.animate(
                withDuration: 0.18,
                animations: {

                    self.moodFaceView.transform =
                        CGAffineTransform(scaleX: 1.12, y: 1.12)

                },
                completion: { _ in

                    UIView.animate(withDuration: 0.18) {
                        self.moodFaceView.transform = .identity
                    }
                }
            )

        } else {

            moodFaceView.rating = validRating
            moodFaceView.setNeedsDisplay()

            moodDescriptionLabel.text =
                descriptions[validRating - 1]
        }
    }

    // MARK: - Navegación

    @objc private func openExercises() {

        navigationController?.pushViewController(
            ExercisesViewController(),
            animated: true
        )
    }

    @objc private func openChat() {

        navigationController?.pushViewController(
            ChatViewController(),
            animated: true
        )
    }

    // MARK: - Llamada de emergencia 113

    @objc private func openEmergency() {

        let alert = UIAlertController(
            title: "Línea 113 - Salud Mental",
            message: """
            Recibe orientación gratuita del Ministerio de Salud.

            La atención está disponible las 24 horas, todos los días.

            Para recibir orientación en salud mental, selecciona la opción 5 al llamar.
            """,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "Llamar al 113", style: .default) { _ in

                #if targetEnvironment(simulator)

                let simulatorAlert = UIAlertController(
                    title: "Simulador de Xcode",
                    message: """
                    El simulador no permite realizar llamadas telefónicas reales.

                    Para probar esta función, ejecuta MindCare en un iPhone físico.
                    """,
                    preferredStyle: .alert
                )

                simulatorAlert.addAction(
                    UIAlertAction(title: "Entendido", style: .default)
                )

                self.present(simulatorAlert, animated: true)

                #else

                guard let url = URL(string: "tel://113") else {
                    print("ERROR: No se pudo crear la URL telefónica.")
                    return
                }

                UIApplication.shared.open(
                    url,
                    options: [:]
                ) { success in

                    if success {
                        print("iOS aceptó la solicitud de apertura del marcador telefónico.")
                    } else {
                        print("ERROR: No se pudo abrir el marcador telefónico.")
                    }
                }

                #endif
            }
        )

        alert.addAction(
            UIAlertAction(title: "Cancelar", style: .cancel)
        )

        present(alert, animated: true)
    }

    // MARK: - Más opciones

    @objc private func openMore() {

        let sheet = UIAlertController(
            title: "Ver más",
            message: nil,
            preferredStyle: .actionSheet
        )

        sheet.addAction(
            UIAlertAction(title: "Diario / bloc de notas", style: .default) { _ in

                self.navigationController?.pushViewController(
                    DiaryViewController(),
                    animated: true
                )
            }
        )

        sheet.addAction(
            UIAlertAction(title: "Mini tareas", style: .default) { _ in

                self.navigationController?.pushViewController(
                    DiaryViewController(startOnTasks: true),
                    animated: true
                )
            }
        )

        sheet.addAction(
            UIAlertAction(title: "Perfil", style: .default) { _ in

                self.navigationController?.pushViewController(
                    ProfileViewController(),
                    animated: true
                )
            }
        )

        sheet.addAction(
            UIAlertAction(title: "Ajustes", style: .default) { _ in

                self.navigationController?.pushViewController(
                    ProfileViewController(),
                    animated: true
                )
            }
        )

        sheet.addAction(
            UIAlertAction(title: "Cancelar", style: .cancel)
        )

        // Compatibilidad con iPad

        if let popover = sheet.popoverPresentationController {

            popover.sourceView = view

            popover.sourceRect = CGRect(
                x: view.bounds.midX,
                y: view.bounds.maxY - 100,
                width: 0,
                height: 0
            )

            popover.permittedArrowDirections = []
        }

        present(sheet, animated: true)
    }
}

// MARK: - Carita personalizada

final class MoodFaceView: UIView {

    var rating: Int = 3

    override init(frame: CGRect) {
        super.init(frame: frame)

        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
        accessibilityLabel = "Expresión del estado de ánimo"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ rect: CGRect) {

        let center = CGPoint(
            x: rect.midX,
            y: rect.midY
        )

        let faceSize = min(
            rect.width,
            rect.height
        ) * 0.88

        let faceRect = CGRect(
            x: center.x - faceSize / 2,
            y: center.y - faceSize / 2,
            width: faceSize,
            height: faceSize
        )

        // Cara amarilla

        let facePath = UIBezierPath(ovalIn: faceRect)

        UIColor.systemYellow.setFill()
        facePath.fill()

        UIColor.label.setStroke()
        facePath.lineWidth = 2.5
        facePath.stroke()

        // Ojos

        let eyeY = center.y - faceSize * 0.12
        let eyeOffset = faceSize * 0.19
        let eyeSize = faceSize * 0.065

        let leftEye = CGRect(
            x: center.x - eyeOffset - eyeSize / 2,
            y: eyeY - eyeSize / 2,
            width: eyeSize,
            height: eyeSize
        )

        let rightEye = CGRect(
            x: center.x + eyeOffset - eyeSize / 2,
            y: eyeY - eyeSize / 2,
            width: eyeSize,
            height: eyeSize
        )

        UIColor.label.setFill()

        UIBezierPath(ovalIn: leftEye).fill()
        UIBezierPath(ovalIn: rightEye).fill()

        // Boca según valoración

        let mouth = UIBezierPath()

        mouth.lineWidth = 3.5
        mouth.lineCapStyle = .round
        mouth.lineJoinStyle = .round

        let mouthY = center.y + faceSize * 0.12
        let mouthWidth = faceSize * 0.36

        let leftPoint = CGPoint(
            x: center.x - mouthWidth / 2,
            y: mouthY
        )

        let rightPoint = CGPoint(
            x: center.x + mouthWidth / 2,
            y: mouthY
        )

        mouth.move(to: leftPoint)

        switch rating {

        case 1:

            // Tristeza marcada

            mouth.addQuadCurve(
                to: rightPoint,
                controlPoint: CGPoint(
                    x: center.x,
                    y: mouthY - faceSize * 0.28
                )
            )

        case 2:

            // Tristeza suave

            mouth.addQuadCurve(
                to: rightPoint,
                controlPoint: CGPoint(
                    x: center.x,
                    y: mouthY - faceSize * 0.13
                )
            )

        case 3:

            // Expresión neutral

            mouth.move(
                to: CGPoint(
                    x: center.x - mouthWidth * 0.35,
                    y: mouthY
                )
            )

            mouth.addLine(
                to: CGPoint(
                    x: center.x + mouthWidth * 0.35,
                    y: mouthY
                )
            )

        case 4:

            // Sonrisa suave

            mouth.addQuadCurve(
                to: rightPoint,
                controlPoint: CGPoint(
                    x: center.x,
                    y: mouthY + faceSize * 0.16
                )
            )

        default:

            // Gran sonrisa

            mouth.addQuadCurve(
                to: rightPoint,
                controlPoint: CGPoint(
                    x: center.x,
                    y: mouthY + faceSize * 0.27
                )
            )
        }

        UIColor.label.setStroke()
        mouth.stroke()
    }
}
