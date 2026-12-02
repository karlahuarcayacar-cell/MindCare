import UIKit

final class DiaryViewController: UIViewController {

    private var notes: [Note] = []
    private var tasks: [TaskItem] = []

    private let segmented = UISegmentedControl(items: ["Notas", "Mini tareas"])
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let emptyLabel = UILabel()
    private let startOnTasks: Bool

    private var showingNotes: Bool {
        segmented.selectedSegmentIndex == 0
    }

    init(startOnTasks: Bool = false) {
        self.startOnTasks = startOnTasks
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Diario"
        view.backgroundColor = .systemBackground

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(addTapped)
        )

        segmented.selectedSegmentIndex = startOnTasks ? 1 : 0
        segmented.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        segmented.translatesAutoresizingMaskIntoConstraints = false

        tableView.dataSource = self
        tableView.delegate = self
        tableView.translatesAutoresizingMaskIntoConstraints = false

        emptyLabel.textColor = .secondaryLabel
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0

        view.addSubview(segmented)
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            segmented.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            segmented.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            segmented.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tableView.topAnchor.constraint(equalTo: segmented.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        refresh()
        loadNotes()
        loadTasks()
    }

    @objc private func segmentChanged() {
        refresh()
    }

    @objc private func addTapped() {
        if showingNotes {
            editNote(nil)
        } else {
            editTask(nil)
        }
    }

    private func loadNotes() {
        APIService.shared.fetchNotes { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let list):
                self.notes = list.map {
                    Note(id: $0.id, text: $0.text, date: $0.createdAt)
                }
                self.refresh()
            case .failure(let error):
                self.presentAPIError(error)
            }
        }
    }

    private func loadTasks() {
        APIService.shared.fetchTasks { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let list):
                self.tasks = list.map {
                    TaskItem(id: $0.id, title: $0.title, lastDone: $0.lastDone)
                }
                self.refresh()
            case .failure(let error):
                self.presentAPIError(error)
            }
        }
    }

    private func refresh() {
        let isEmpty = showingNotes ? notes.isEmpty : tasks.isEmpty
        emptyLabel.text = showingNotes
            ? "Aún no tienes notas.\nToca + para escribir lo que sientes."
            : "No tienes mini tareas.\nToca + para agregar una."
        tableView.backgroundView = isEmpty ? emptyLabel : nil
        tableView.reloadData()
    }

    private func editNote(_ note: Note?) {
        let alert = UIAlertController(
            title: note == nil ? "Nueva nota" : "Editar nota",
            message: nil,
            preferredStyle: .alert
        )

        alert.addTextField { field in
            field.placeholder = "¿Qué tienes en mente?"
            field.text = note?.text
            field.autocapitalizationType = .sentences
        }

        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Guardar", style: .default) { [weak self] _ in
            guard let self = self else { return }

            let text = alert.textFields?.first?.text?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !text.isEmpty else { return }

            let completion: (Result<APIService.NoteDTO, APIService.APIError>) -> Void = { [weak self] result in
                guard let self = self else { return }

                switch result {
                case .success:
                    self.loadNotes()
                case .failure(let error):
                    self.presentAPIError(error)
                }
            }

            if let note = note {
                APIService.shared.updateNote(
                    id: note.id,
                    text: text,
                    completion: completion
                )
            } else {
                APIService.shared.createNote(text: text, completion: completion)
            }
        })

        present(alert, animated: true)
    }

    private func editTask(_ task: TaskItem?) {
        let alert = UIAlertController(
            title: task == nil ? "Nueva mini tarea" : "Editar mini tarea",
            message: nil,
            preferredStyle: .alert
        )

        alert.addTextField { field in
            field.placeholder = "Ej: Estirarme 5 minutos"
            field.text = task?.title
            field.autocapitalizationType = .sentences
        }

        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Guardar", style: .default) { [weak self] _ in
            guard let self = self else { return }

            let text = alert.textFields?.first?.text?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !text.isEmpty else { return }

            let completion: (Result<APIService.TaskDTO, APIService.APIError>) -> Void = { [weak self] result in
                guard let self = self else { return }

                switch result {
                case .success:
                    self.loadTasks()
                case .failure(let error):
                    self.presentAPIError(error)
                }
            }

            if let task = task {
                APIService.shared.updateTask(
                    id: task.id,
                    title: text,
                    completion: completion
                )
            } else {
                APIService.shared.createTask(title: text, completion: completion)
            }
        })

        present(alert, animated: true)
    }
}

extension DiaryViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        showingNotes ? notes.count : tasks.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard !showingNotes else { return nil }
        let done = tasks.filter { $0.isDoneToday }.count
        return tasks.isEmpty ? nil : "Hoy: \(done) de \(tasks.count) completadas"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        var content = cell.defaultContentConfiguration()

        if showingNotes {
            let note = notes[indexPath.row]
            content.text = note.text
            content.textProperties.numberOfLines = 0
            content.secondaryText = Self.dateFormatter.string(from: note.date)
            content.secondaryTextProperties.color = .secondaryLabel
            cell.accessoryType = .none
        } else {
            let task = tasks[indexPath.row]
            content.text = task.title
            content.textProperties.numberOfLines = 0
            content.image = UIImage(
                systemName: task.isDoneToday ? "checkmark.circle.fill" : "circle"
            )
            content.imageProperties.tintColor = task.isDoneToday ? .systemGreen : .systemGray
            content.textProperties.color = task.isDoneToday ? .secondaryLabel : .label
        }

        cell.contentConfiguration = content
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        if showingNotes {
            editNote(notes[indexPath.row])
            return
        }

        let id = tasks[indexPath.row].id

        APIService.shared.toggleTask(id: id) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success:
                self.loadTasks()
            case .failure(let error):
                self.presentAPIError(error)
            }
        }
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        var actions: [UIContextualAction] = []

        let notesMode = showingNotes
        let noteId = notesMode ? notes[indexPath.row].id : nil
        let taskId = notesMode ? nil : tasks[indexPath.row].id
        let editableTask = notesMode ? nil : tasks[indexPath.row]

        let delete = UIContextualAction(style: .destructive, title: "Borrar") { [weak self] _, _, done in
            guard let self = self else {
                done(false)
                return
            }

            done(true)

            if let noteId = noteId {
                APIService.shared.deleteNote(id: noteId) { [weak self] result in
                    guard let self = self else { return }

                    switch result {
                    case .success:
                        self.loadNotes()
                    case .failure(let error):
                        self.refresh()
                        self.presentAPIError(error)
                    }
                }
            } else if let taskId = taskId {
                APIService.shared.deleteTask(id: taskId) { [weak self] result in
                    guard let self = self else { return }

                    switch result {
                    case .success:
                        self.loadTasks()
                    case .failure(let error):
                        self.refresh()
                        self.presentAPIError(error)
                    }
                }
            }
        }
        actions.append(delete)

        if let editableTask = editableTask {
            let edit = UIContextualAction(style: .normal, title: "Editar") { [weak self] _, _, done in
                self?.editTask(editableTask)
                done(true)
            }
            edit.backgroundColor = .systemBlue
            actions.append(edit)
        }

        return UISwipeActionsConfiguration(actions: actions)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_PE")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}
