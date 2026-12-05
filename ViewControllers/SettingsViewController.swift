//
//  SettingsViewController.swift
//  DashX Demo
//
//  Created by Appala Naidu Uppada on 22/07/22.
//

import UIKit
import DashX

class SettingsViewController: UIViewController {
    static let identifier = "SettingsViewController"

    // MARK: - Outlets
    @IBOutlet weak var preferencesStackView: UIStackView!
    private var rightBarButton: UIBarButtonItem!

    private var preferences: [String: Preference] = [:]
    private var preferenceSwitches: [String: UISwitch] = [:]

    private var isPreferencesLoading: Bool = false {
        didSet {
            if self.isPreferencesLoading {
                self.showProgressView(canShowBackground: !isLoadedAlready)
            } else {
                self.hideProgressView()
            }
        }
    }
    private var isLoadedAlready: Bool = false

    // MARK: - ViewDidLoad
    override func viewDidLoad() {
        super.viewDidLoad()

        setUpRightBarButton()
        self.navigationItem.title = "Preferences"
    }

    // MARK: - ViewWillAppear
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        fetchStoredPreferences()
    }

    // MARK: - TraitCollectionDidChange
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        setupThemedNavigationBar(for: traitCollection.userInterfaceStyle)
    }

    func setUpRightBarButton() {
        rightBarButton = UIBarButtonItem(title: "Save", style: .plain, target: self, action: #selector(rightBarButtonTapped))
        rightBarButton.tintColor = .systemBlue
        rightBarButton.isEnabled = false
        self.navigationItem.rightBarButtonItem = rightBarButton
    }

    // MARK: - Actions
    @objc
    func rightBarButtonTapped() {
        saveStoredPreferences()
    }

    func fetchStoredPreferences() {
        isPreferencesLoading = true
        isLoadedAlready = true
        DashX.fetchStoredPreferences { result in
            DispatchQueue.main.async {
                self.isPreferencesLoading = false
                switch result {
                case .success(let preferenceData):
                    do {
                        self.preferences = try Self.decodePreferences(preferenceData)
                        self.renderPreferences()
                    } catch {
                        self.showError(with: error.localizedDescription)
                    }
                case .failure(let error):
                    self.showError(with: error.localizedDescription)
                }
            }
        }
    }

    func saveStoredPreferences() {
        var updatedPreferences = preferences
        for (key, preferenceSwitch) in preferenceSwitches {
            updatedPreferences[key]?.enabled = preferenceSwitch.isOn
        }

        guard let data = try? JSONEncoder().encode(updatedPreferences),
              let preferenceData = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            showError(with: "Unable to encode the preferences.")
            return
        }

        isPreferencesLoading = true
        DashX.saveStoredPreferences(preferenceData: preferenceData) { result in
            DispatchQueue.main.async {
                self.isPreferencesLoading = false
                switch result {
                case .success(true):
                    self.preferences = updatedPreferences
                    self.showSuccess(with: "Preferences saved.")
                case .success(false):
                    self.showError(with: "DashX did not save the preferences.")
                case .failure(let error):
                    self.showError(with: error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Preferences

    private static func decodePreferences(_ preferenceData: [String: Any?]) throws -> [String: Preference] {
        let json = try JSONSerialization.data(withJSONObject: preferenceData.compactMapValues { $0 })
        return try JSONDecoder().decode([String: Preference].self, from: json)
    }

    private func renderPreferences() {
        preferencesStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        preferenceSwitches = [:]
        rightBarButton.isEnabled = !preferences.isEmpty

        guard !preferences.isEmpty else {
            preferencesStackView.addArrangedSubview(
                makeLabel("No preferences are configured for this project.", style: .body, color: .secondaryLabel)
            )
            return
        }

        for key in preferences.keys.sorted() {
            let preferenceSwitch = UISwitch()
            preferenceSwitch.isOn = preferences[key]?.enabled ?? false
            preferenceSwitches[key] = preferenceSwitch
            preferencesStackView.addArrangedSubview(makeRow(for: key, preferenceSwitch: preferenceSwitch))
        }
    }

    private func makeRow(for key: String, preferenceSwitch: UISwitch) -> UIView {
        let title = key.replacingOccurrences(of: "[-_]", with: " ", options: .regularExpression)
        let labels = UIStackView(arrangedSubviews: [
            makeLabel(title.prefix(1).uppercased() + title.dropFirst(), style: .body, color: .label),
            makeLabel(key, style: .caption1, color: .secondaryLabel)
        ])
        labels.axis = .vertical

        preferenceSwitch.setContentHuggingPriority(.required, for: .horizontal)
        preferenceSwitch.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [labels, preferenceSwitch])
        row.alignment = .center
        row.spacing = 20
        return row
    }

    private func makeLabel(_ text: String, style: UIFont.TextStyle, color: UIColor) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.textColor = color
        label.numberOfLines = 0
        return label
    }
}
