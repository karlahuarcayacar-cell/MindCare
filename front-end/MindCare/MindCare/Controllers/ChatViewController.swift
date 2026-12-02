import UIKit

final class ChatViewController: UIViewController {

    // MARK: - Variables

    private var messages: [ChatMessage] = [
        ChatMessage(
            role: .model,
            text: "Hola, soy tu acompañante de MindCare 💙 ¿Cómo te sientes hoy? Cuéntame lo que quieras."
        )
    ]

    private var isTyping = false
    private let tableView = UITableView()
    private let inputField = UITextField()
    private let sendButton = UIButton(type: .system)
    private let crisisBanner = UIButton(type: .system)

    private let riskWords = [
        "suicid",
        "quitarme la vida",
        "matarme",
        "acabar con todo",
        "no quiero vivir",
        "quiero morir",
        "hacerme dano",
        "cortarme",
        "terminar con mi vida",
        "no vale la pena vivir"
    ]

    // MARK: - Ciclo de vida

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "MindCare"
        view.backgroundColor = .systemBackground

        setupUI()
        setupKeyboardDismiss()
    }

    // MARK: - Configuración de interfaz

    private func setupUI() {

        // Banner de ayuda

        var bannerConfig = UIButton.Configuration.filled()
        bannerConfig.title = "Ayuda urgente - Línea 113"
        bannerConfig.image = UIImage(systemName: "phone.fill")
        bannerConfig.imagePadding = 8
        bannerConfig.baseBackgroundColor = .systemRed
        bannerConfig.cornerStyle = .medium

        crisisBanner.configuration = bannerConfig
        crisisBanner.isHidden = true

        crisisBanner.addTarget(
            self,
            action: #selector(openEmergency),
            for: .touchUpInside
        )

        // Tabla de mensajes

        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.allowsSelection = false
        tableView.keyboardDismissMode = .interactive
        tableView.backgroundColor = .systemBackground

        tableView.register(
            BubbleCell.self,
            forCellReuseIdentifier: BubbleCell.id
        )

        tableView.estimatedRowHeight = 70
        tableView.rowHeight = UITableView.automaticDimension

        // Contenedor principal

        let content = UIStackView(
            arrangedSubviews: [crisisBanner, tableView]
        )

        content.axis = .vertical
        content.spacing = 8
        content.translatesAutoresizingMaskIntoConstraints = false

        // Barra inferior

        let inputBar = UIView()
        inputBar.backgroundColor = .secondarySystemBackground
        inputBar.translatesAutoresizingMaskIntoConstraints = false

        // Campo de texto

        inputField.placeholder = "Escribe un mensaje..."
        inputField.borderStyle = .roundedRect
        inputField.returnKeyType = .send
        inputField.autocorrectionType = .yes
        inputField.delegate = self

        // Botón enviar

        sendButton.setImage(
            UIImage(systemName: "arrow.up.circle.fill"),
            for: .normal
        )

        sendButton.tintColor = .systemTeal

        sendButton.addTarget(
            self,
            action: #selector(sendTapped),
            for: .touchUpInside
        )

        // Agregar controles

        [inputField, sendButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            inputBar.addSubview($0)
        }

        view.addSubview(content)
        view.addSubview(inputBar)

        // Constraints

        NSLayoutConstraint.activate([

            content.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor
            ),

            content.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            content.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            content.bottomAnchor.constraint(
                equalTo: inputBar.topAnchor
            ),

            inputBar.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            inputBar.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            inputBar.bottomAnchor.constraint(
                equalTo: view.keyboardLayoutGuide.topAnchor
            ),

            inputField.topAnchor.constraint(
                equalTo: inputBar.topAnchor,
                constant: 8
            ),

            inputField.bottomAnchor.constraint(
                equalTo: inputBar.bottomAnchor,
                constant: -8
            ),

            inputField.leadingAnchor.constraint(
                equalTo: inputBar.leadingAnchor,
                constant: 12
            ),

            inputField.trailingAnchor.constraint(
                equalTo: sendButton.leadingAnchor,
                constant: -8
            ),

            inputField.heightAnchor.constraint(
                equalToConstant: 38
            ),

            sendButton.trailingAnchor.constraint(
                equalTo: inputBar.trailingAnchor,
                constant: -12
            ),

            sendButton.centerYAnchor.constraint(
                equalTo: inputField.centerYAnchor
            ),

            sendButton.widthAnchor.constraint(
                equalToConstant: 38
            ),

            sendButton.heightAnchor.constraint(
                equalToConstant: 38
            )
        ])
    }

    // MARK: - Ocultar teclado

    private func setupKeyboardDismiss() {

        let tap = UITapGestureRecognizer(
            target: self,
            action: #selector(dismissKeyboard)
        )

        tap.cancelsTouchesInView = false
        tableView.addGestureRecognizer(tap)
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    // MARK: - Enviar mensajes

    @objc private func sendTapped() {

        let text = inputField.text?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        guard !text.isEmpty, !isTyping else {
            return
        }

        inputField.text = nil

        // Comprobar si necesita atención urgente

        if containsRisk(text) {
            crisisBanner.isHidden = false
        }

        // Agregar mensaje del usuario

        messages.append(
            ChatMessage(role: .user, text: text)
        )

        setTyping(true)

        // Preparar historial para Gemini

        let history = Array(
            messages.drop(while: { $0.role == .model })
        )

        print("ENVIANDO MENSAJE A GEMINI")

        GeminiService.shared.send(history: history) {
            [weak self] result in

            DispatchQueue.main.async {

                guard let self = self else {
                    return
                }

                self.setTyping(false)

                switch result {

                case .success(let reply):

                    print("RESPUESTA COMPLETA DE GEMINI: \(reply)")

                    print(
                        "¿CONTIENE CORAZÓN AZUL?: \(reply.contains("💙"))"
                    )

                    self.messages.append(
                        ChatMessage(role: .model, text: reply)
                    )

                    print("GEMINI RESPONDIÓ CORRECTAMENTE")

                case .failure(let error):

                    print("ERROR GEMINI: \(error.localizedDescription)")

                    self.messages.append(
                        ChatMessage(
                            role: .model,
                            text: "No pude responder en este momento. El servicio puede estar temporalmente ocupado. Puedes intentarlo nuevamente. Si necesitas apoyo urgente, busca ayuda de una persona de confianza."
                        )
                    )
                }

                self.tableView.reloadData()
                self.scrollToBottom()
            }
        }
    }

    // MARK: - Estado de escritura

    private func setTyping(_ value: Bool) {

        isTyping = value
        sendButton.isEnabled = !value
        inputField.isEnabled = !value

        tableView.reloadData()
        scrollToBottom()
    }

    // MARK: - Desplazamiento

    private func scrollToBottom() {

        let rows = tableView.numberOfRows(inSection: 0)

        guard rows > 0 else {
            return
        }

        tableView.scrollToRow(
            at: IndexPath(row: rows - 1, section: 0),
            at: .bottom,
            animated: true
        )
    }

    // MARK: - Detección de riesgo

    private func containsRisk(_ text: String) -> Bool {

        let clean = text.folding(
            options: [.diacriticInsensitive, .caseInsensitive],
            locale: .current
        )

        return riskWords.contains {
            clean.contains($0)
        }
    }

    // MARK: - Ayuda urgente

    @objc private func openEmergency() {

        navigationController?.pushViewController(
            EmergencyViewController(),
            animated: true
        )
    }
}

// MARK: - UITableViewDataSource

extension ChatViewController: UITableViewDataSource {

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {

        return messages.count + (isTyping ? 1 : 0)
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: BubbleCell.id,
            for: indexPath
        ) as! BubbleCell

        if indexPath.row < messages.count {

            let message = messages[indexPath.row]

            cell.configure(
                text: message.text,
                isUser: message.role == .user
            )

        } else {

            cell.configure(
                text: "Escribiendo…",
                isUser: false
            )
        }

        return cell
    }
}

// MARK: - UITextFieldDelegate

extension ChatViewController: UITextFieldDelegate {

    func textFieldShouldReturn(
        _ textField: UITextField
    ) -> Bool {

        sendTapped()
        return true
    }
}

// MARK: - Celda de mensajes

final class BubbleCell: UITableViewCell {

    static let id = "BubbleCell"

    private let bubble = UIView()
    private let label = UILabel()

    private var leadingConstraint: NSLayoutConstraint!
    private var trailingConstraint: NSLayoutConstraint!

    override init(
        style: UITableViewCell.CellStyle,
        reuseIdentifier: String?
    ) {

        super.init(style: style, reuseIdentifier: reuseIdentifier)

        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        // Burbuja

        bubble.translatesAutoresizingMaskIntoConstraints = false
        bubble.layer.cornerRadius = 16
        bubble.clipsToBounds = true

        // Texto

        label.translatesAutoresizingMaskIntoConstraints = false
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 17)
        label.adjustsFontForContentSizeCategory = true
        label.allowsDefaultTighteningForTruncation = false

        label.setContentCompressionResistancePriority(
            .required,
            for: .horizontal
        )

        contentView.addSubview(bubble)
        bubble.addSubview(label)

        // Restricciones de alineación

        leadingConstraint = bubble.leadingAnchor.constraint(
            equalTo: contentView.leadingAnchor,
            constant: 12
        )

        trailingConstraint = bubble.trailingAnchor.constraint(
            equalTo: contentView.trailingAnchor,
            constant: -12
        )

        // Restricciones generales

        NSLayoutConstraint.activate([

            bubble.topAnchor.constraint(
                equalTo: contentView.topAnchor,
                constant: 4
            ),

            bubble.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor,
                constant: -4
            ),

            bubble.widthAnchor.constraint(
                lessThanOrEqualTo: contentView.widthAnchor,
                multiplier: 0.78
            ),

            label.topAnchor.constraint(
                equalTo: bubble.topAnchor,
                constant: 10
            ),

            label.bottomAnchor.constraint(
                equalTo: bubble.bottomAnchor,
                constant: -10
            ),

            label.leadingAnchor.constraint(
                equalTo: bubble.leadingAnchor,
                constant: 14
            ),

            label.trailingAnchor.constraint(
                equalTo: bubble.trailingAnchor,
                constant: -14
            )
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Configurar mensaje

    func configure(text: String, isUser: Bool) {

        // Desactivar ambas restricciones

        NSLayoutConstraint.deactivate([
            leadingConstraint,
            trailingConstraint
        ])

        // Activar solo la alineación necesaria

        if isUser {
            trailingConstraint.isActive = true
        } else {
            leadingConstraint.isActive = true
        }

        // Colores

        bubble.backgroundColor = isUser
            ? .systemBlue
            : .secondarySystemBackground

        label.textColor = isUser
            ? .white
            : .label

        // Crear texto con formato

        let attributed = NSMutableAttributedString(
            string: text,
            attributes: [
                .font: label.font as Any,
                .foregroundColor: label.textColor as Any
            ]
        )

        // Buscar corazones azules

        let originalText = text as NSString

        var ranges: [NSRange] = []

        var searchRange = NSRange(
            location: 0,
            length: originalText.length
        )

        while searchRange.length > 0 {

            let found = originalText.range(
                of: "💙",
                options: [],
                range: searchRange
            )

            if found.location == NSNotFound {
                break
            }

            ranges.append(found)

            let nextLocation = NSMaxRange(found)

            searchRange = NSRange(
                location: nextLocation,
                length: originalText.length - nextLocation
            )
        }

        // Sustituir cada emoji por un SF Symbol

        for range in ranges.reversed() {

            let attachment = NSTextAttachment()

            let heartImage = UIImage(
                systemName: "heart.fill",
                withConfiguration: UIImage.SymbolConfiguration(
                    pointSize: 17,
                    weight: .regular
                )
            )?.withTintColor(
                .systemBlue,
                renderingMode: .alwaysOriginal
            )

            attachment.image = heartImage

            attachment.bounds = CGRect(
                x: 0,
                y: -3,
                width: 17,
                height: 16
            )

            attributed.replaceCharacters(
                in: range,
                with: NSAttributedString(attachment: attachment)
            )
        }

        label.attributedText = attributed
    }
}
