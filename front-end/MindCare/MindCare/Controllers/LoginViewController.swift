import UIKit

final class LoginViewController: UIViewController {

    private let modeControl = UISegmentedControl(items: ["Iniciar sesión", "Crear cuenta"])
    private let nameField = UITextField()
    private let emailField = UITextField()
    private let passwordField = UITextField()
    private let actionButton = UIButton(type: .system)

    private var isRegistering: Bool {
        modeControl.selectedSegmentIndex == 1
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.hidesBackButton = true

        let title = UILabel()
        title.text = "MindCare"
        title.font = .systemFont(ofSize: 34, weight: .bold)
        title.textAlignment = .center

        let subtitle = UILabel()
        subtitle.text = "Tu acompañante de bienestar emocional"
        subtitle.font = .systemFont(ofSize: 15)
        subtitle.textColor = .secondaryLabel
        subtitle.textAlignment = .center
        subtitle.numberOfLines = 0

        modeControl.selectedSegmentIndex = 0
        modeControl.addTarget(self, action: #selector(modeChanged), for: .valueChanged)

        configureField(nameField, placeholder: "Nombre", keyboard: .default)
        nameField.autocapitalizationType = .words
        nameField.textContentType = .name
        nameField.isHidden = true

        configureField(emailField, placeholder: "Correo", keyboard: .emailAddress)
        emailField.autocapitalizationType = .none
        emailField.textContentType = .username

        configureField(passwordField, placeholder: "Contraseña", keyboard: .default)
        passwordField.isSecureTextEntry = true
        passwordField.textContentType = .password

        var config = UIButton.Configuration.filled()
        config.title = "Entrar"
        config.cornerStyle = .medium
        actionButton.configuration = config
        actionButton.addTarget(self, action: #selector(submit), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [
            title,
            subtitle,
            modeControl,
            nameField,
            emailField,
            passwordField,
            actionButton
        ])
        stack.axis = .vertical
        stack.spacing = 16
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            nameField.heightAnchor.constraint(equalToConstant: 44),
            emailField.heightAnchor.constraint(equalToConstant: 44),
            passwordField.heightAnchor.constraint(equalToConstant: 44),
            actionButton.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    private func configureField(
        _ field: UITextField,
        placeholder: String,
        keyboard: UIKeyboardType
    ) {
        field.placeholder = placeholder
        field.borderStyle = .roundedRect
        field.keyboardType = keyboard
        field.returnKeyType = .next
        field.autocorrectionType = .no
    }

    @objc private func modeChanged() {
        nameField.isHidden = !isRegistering
        actionButton.configuration?.title = isRegistering ? "Crear cuenta" : "Entrar"
        setLoading(false)
        view.endEditing(true)
    }

    @objc private func submit() {
        view.endEditing(true)

        let name = nameField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let email = emailField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let password = passwordField.text ?? ""

        guard !email.isEmpty, email.contains("@") else {
            showValidation("Ingresa un correo válido.")
            return
        }

        guard !password.isEmpty else {
            showValidation("Ingresa tu contraseña.")
            return
        }

        if isRegistering {
            guard !name.isEmpty else {
                showValidation("Ingresa tu nombre.")
                return
            }

            guard password.count >= 8 else {
                showValidation("La contraseña debe tener al menos 8 caracteres.")
                return
            }
        }

        setLoading(true)

        let completion: (Result<APIService.AuthResponseDTO, APIService.APIError>) -> Void = { [weak self] result in
            guard let self = self else { return }
            self.setLoading(false)

            switch result {
            case .success(let response):
                StorageService.shared.saveUser(
                    User(name: response.user.name, email: response.user.email)
                )
                self.passwordField.text = nil
                self.navigationController?.pushViewController(
                    WelcomeViewController(),
                    animated: true
                )
            case .failure(let error):
                self.presentAPIError(error)
            }
        }

        if isRegistering {
            APIService.shared.register(
                name: name,
                email: email,
                password: password,
                completion: completion
            )
        } else {
            APIService.shared.login(
                email: email,
                password: password,
                completion: completion
            )
        }
    }

    private func showValidation(_ message: String) {
        let alert = UIAlertController(
            title: "Revisa los datos",
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Entendido", style: .default))
        present(alert, animated: true)
    }

    private func setLoading(_ loading: Bool) {
        modeControl.isEnabled = !loading
        nameField.isEnabled = !loading
        emailField.isEnabled = !loading
        passwordField.isEnabled = !loading
        actionButton.isEnabled = !loading
        actionButton.configuration?.showsActivityIndicator = loading
        actionButton.configuration?.title =
            loading ? nil : (isRegistering ? "Crear cuenta" : "Entrar")
    }
}
