import UIKit
import ARKit
import SceneKit
import simd

struct ARMeasurementResult {
    let width: Double
    let height: Double
    let area: Double
    let angle: Double
}

final class ARMeasurementViewController: UIViewController, ARSCNViewDelegate, ARSessionDelegate {
    var onMeasurementComplete: ((ARMeasurementResult) -> Void)?
    var onCancel: (() -> Void)?

    private let sceneView = ARSCNView(frame: .zero)
    private let statusLabel = UILabel()
    private let instructionLabel = UILabel()
    private let resultLabel = UILabel()
    private let markButton = UIButton(type: .system)
    private let resetButton = UIButton(type: .system)
    private let cancelButton = UIButton(type: .system)
    private let reticle = UIView()

    private var latestHit: SIMD3<Float>?
    private var capturedPoints: [SIMD3<Float>] = []
    private var completedResult: ARMeasurementResult?

    override var prefersStatusBarHidden: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureScene()
        configureOverlay()
        startTracking()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sceneView.session.pause()
    }

    private func configureScene() {
        sceneView.translatesAutoresizingMaskIntoConstraints = false
        sceneView.automaticallyUpdatesLighting = true
        sceneView.delegate = self
        sceneView.session.delegate = self
        sceneView.debugOptions = []
        view.addSubview(sceneView)

        NSLayoutConstraint.activate([
            sceneView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sceneView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sceneView.topAnchor.constraint(equalTo: view.topAnchor),
            sceneView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func configureOverlay() {
        let topPanel = makePanel()
        let bottomPanel = makePanel()

        [statusLabel, instructionLabel, resultLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            $0.textColor = .white
            $0.numberOfLines = 0
            $0.textAlignment = .center
        }

        statusLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        statusLabel.text = "Iniciando rastreamento ARKit..."
        statusLabel.textColor = UIColor(red: 0.86, green: 0.82, blue: 0.75, alpha: 1)

        instructionLabel.font = .systemFont(ofSize: 15, weight: .bold)
        instructionLabel.text = "Aponte para o canto superior esquerdo da parede."

        resultLabel.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        resultLabel.text = "Marque três cantos da parede para obter largura, altura e área."
        resultLabel.textColor = UIColor(white: 0.92, alpha: 1)

        view.addSubview(topPanel)
        topPanel.addSubview(statusLabel)
        topPanel.addSubview(instructionLabel)
        view.addSubview(bottomPanel)
        bottomPanel.addSubview(resultLabel)

        reticle.translatesAutoresizingMaskIntoConstraints = false
        reticle.layer.borderColor = UIColor.white.cgColor
        reticle.layer.borderWidth = 2
        reticle.layer.cornerRadius = 19
        reticle.isUserInteractionEnabled = false
        view.addSubview(reticle)

        let vertical = UIView()
        vertical.translatesAutoresizingMaskIntoConstraints = false
        vertical.backgroundColor = .white
        let horizontal = UIView()
        horizontal.translatesAutoresizingMaskIntoConstraints = false
        horizontal.backgroundColor = .white
        reticle.addSubview(vertical)
        reticle.addSubview(horizontal)

        NSLayoutConstraint.activate([
            topPanel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            topPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            topPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            statusLabel.topAnchor.constraint(equalTo: topPanel.topAnchor, constant: 14),
            statusLabel.leadingAnchor.constraint(equalTo: topPanel.leadingAnchor, constant: 14),
            statusLabel.trailingAnchor.constraint(equalTo: topPanel.trailingAnchor, constant: -14),
            instructionLabel.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 8),
            instructionLabel.leadingAnchor.constraint(equalTo: topPanel.leadingAnchor, constant: 14),
            instructionLabel.trailingAnchor.constraint(equalTo: topPanel.trailingAnchor, constant: -14),
            instructionLabel.bottomAnchor.constraint(equalTo: topPanel.bottomAnchor, constant: -14),

            bottomPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            bottomPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            bottomPanel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            resultLabel.topAnchor.constraint(equalTo: bottomPanel.topAnchor, constant: 14),
            resultLabel.leadingAnchor.constraint(equalTo: bottomPanel.leadingAnchor, constant: 14),
            resultLabel.trailingAnchor.constraint(equalTo: bottomPanel.trailingAnchor, constant: -14),

            reticle.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            reticle.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            reticle.widthAnchor.constraint(equalToConstant: 38),
            reticle.heightAnchor.constraint(equalToConstant: 38),
            vertical.centerXAnchor.constraint(equalTo: reticle.centerXAnchor),
            vertical.centerYAnchor.constraint(equalTo: reticle.centerYAnchor),
            vertical.widthAnchor.constraint(equalToConstant: 2),
            vertical.heightAnchor.constraint(equalToConstant: 54),
            horizontal.centerXAnchor.constraint(equalTo: reticle.centerXAnchor),
            horizontal.centerYAnchor.constraint(equalTo: reticle.centerYAnchor),
            horizontal.widthAnchor.constraint(equalToConstant: 54),
            horizontal.heightAnchor.constraint(equalToConstant: 2)
        ])

        markButton.setTitle("Marcar ponto", for: .normal)
        markButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
        markButton.backgroundColor = UIColor(red: 0.88, green: 0.77, blue: 0.61, alpha: 1)
        markButton.setTitleColor(UIColor(red: 0.13, green: 0.11, blue: 0.09, alpha: 1), for: .normal)
        markButton.layer.cornerRadius = 13
        markButton.isEnabled = false
        markButton.addTarget(self, action: #selector(markOrFinish), for: .touchUpInside)

        resetButton.setTitle("Recomeçar", for: .normal)
        resetButton.setTitleColor(.white, for: .normal)
        resetButton.backgroundColor = UIColor(white: 1, alpha: 0.13)
        resetButton.layer.cornerRadius = 12
        resetButton.addTarget(self, action: #selector(resetPoints), for: .touchUpInside)

        cancelButton.setTitle("Sair", for: .normal)
        cancelButton.setTitleColor(.white, for: .normal)
        cancelButton.backgroundColor = UIColor(white: 1, alpha: 0.13)
        cancelButton.layer.cornerRadius = 12
        cancelButton.addTarget(self, action: #selector(cancel), for: .touchUpInside)

        let actions = UIStackView(arrangedSubviews: [markButton, resetButton, cancelButton])
        actions.translatesAutoresizingMaskIntoConstraints = false
        actions.axis = .horizontal
        actions.spacing = 8
        actions.distribution = .fillProportionally
        bottomPanel.addSubview(actions)

        NSLayoutConstraint.activate([
            actions.topAnchor.constraint(equalTo: resultLabel.bottomAnchor, constant: 12),
            actions.leadingAnchor.constraint(equalTo: bottomPanel.leadingAnchor, constant: 12),
            actions.trailingAnchor.constraint(equalTo: bottomPanel.trailingAnchor, constant: -12),
            actions.bottomAnchor.constraint(equalTo: bottomPanel.bottomAnchor, constant: -12),
            markButton.heightAnchor.constraint(equalToConstant: 46),
            resetButton.heightAnchor.constraint(equalToConstant: 46),
            cancelButton.heightAnchor.constraint(equalToConstant: 46),
            markButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 130)
        ])
    }

    private func makePanel() -> UIView {
        let panel = UIView()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.backgroundColor = UIColor(red: 0.05, green: 0.07, blue: 0.08, alpha: 0.88)
        panel.layer.borderColor = UIColor(white: 1, alpha: 0.16).cgColor
        panel.layer.borderWidth = 1
        panel.layer.cornerRadius = 18
        return panel
    }

    private func startTracking() {
        guard ARWorldTrackingConfiguration.isSupported else {
            statusLabel.text = "Este aparelho não oferece rastreamento espacial ARKit."
            return
        }
        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.vertical]
        sceneView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
        statusLabel.text = "Movimente o iPhone lentamente para reconhecer a parede."
    }

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            switch frame.camera.trackingState {
            case .normal:
                self.statusLabel.text = self.latestHit == nil
                    ? "Rastreamento ativo. Aponte a mira para a parede."
                    : "Parede localizada. Marque o ponto quando a mira estiver no canto."
            case .notAvailable:
                self.statusLabel.text = "Rastreamento indisponível. Reinicie a sessão."
            case .limited(let reason):
                switch reason {
                case .insufficientFeatures:
                    self.statusLabel.text = "Poucos detalhes visuais. Mova o aparelho e evite uma parede totalmente lisa."
                case .excessiveMotion:
                    self.statusLabel.text = "Movimento muito rápido. Mova o iPhone mais devagar."
                case .initializing:
                    self.statusLabel.text = "Inicializando rastreamento..."
                case .relocalizing:
                    self.statusLabel.text = "Recuperando posição no ambiente..."
                @unknown default:
                    self.statusLabel.text = "Rastreamento limitado. Movimente o aparelho lentamente."
                }
            }
            self.refreshCenterHit()
        }
    }

    private func refreshCenterHit() {
        let center = CGPoint(x: sceneView.bounds.midX, y: sceneView.bounds.midY)
        let query = sceneView.raycastQuery(
            from: center,
            allowing: .existingPlaneGeometry,
            alignment: .vertical
        ) ?? sceneView.raycastQuery(
            from: center,
            allowing: .estimatedPlane,
            alignment: .vertical
        )

        guard let query, let hit = sceneView.session.raycast(query).first else {
            latestHit = nil
            markButton.isEnabled = completedResult != nil
            return
        }

        let translation = hit.worldTransform.columns.3
        latestHit = SIMD3<Float>(translation.x, translation.y, translation.z)
        markButton.isEnabled = completedResult != nil || latestHit != nil
    }

    @objc private func markOrFinish() {
        if let completedResult {
            onMeasurementComplete?(completedResult)
            return
        }
        refreshCenterHit()
        guard let point = latestHit else {
            statusLabel.text = "Nenhum ponto detectado. Mova a mira para a parede."
            return
        }

        capturedPoints.append(point)
        addMarker(at: point)

        switch capturedPoints.count {
        case 1:
            instructionLabel.text = "Ponto 1 salvo. Agora marque o canto superior direito."
            resultLabel.text = "Ponto 1 registrado."
        case 2:
            let width = distance(capturedPoints[0], capturedPoints[1])
            instructionLabel.text = "Largura: \(format(Double(width))). Agora marque o canto inferior esquerdo."
            resultLabel.text = "Largura: \(format(Double(width)))\nMarque a altura a partir do primeiro ponto."
        case 3:
            completedResult = calculateResult()
            guard let result = completedResult else {
                capturedPoints.removeLast()
                statusLabel.text = "Pontos inválidos. Confira os três cantos e tente novamente."
                return
            }
            instructionLabel.text = "Medição concluída. Confira os valores."
            resultLabel.text = "Largura: \(format(result.width))  ·  Altura: \(format(result.height))\nÁrea: \(String(format: "%.2f", result.area)) m²"
            markButton.setTitle("Usar medidas", for: .normal)
            markButton.isEnabled = true
        default:
            break
        }
    }

    private func calculateResult() -> ARMeasurementResult? {
        guard capturedPoints.count == 3 else { return nil }
        let p1 = capturedPoints[0]
        let p2 = capturedPoints[1]
        let p3 = capturedPoints[2]

        let widthVector = p2 - p1
        let heightVector = p3 - p1
        let width = simd_length(widthVector)
        let height = simd_length(heightVector)
        guard width > 0.05, height > 0.05 else { return nil }

        let dot = simd_dot(widthVector, heightVector)
        let cosine = max(-1.0, min(1.0, Double(dot / (width * height))))
        let angle = acos(cosine) * 180.0 / .pi
        let area = Double(simd_length(simd_cross(widthVector, heightVector)))

        return ARMeasurementResult(
            width: Double(width),
            height: Double(height),
            area: area,
            angle: angle
        )
    }

    private func addMarker(at position: SIMD3<Float>) {
        let sphere = SCNSphere(radius: 0.012)
        sphere.firstMaterial?.diffuse.contents = UIColor(red: 0.95, green: 0.78, blue: 0.50, alpha: 1)
        let node = SCNNode(geometry: sphere)
        node.position = SCNVector3(position.x, position.y, position.z)
        sceneView.scene.rootNode.addChildNode(node)
    }

    private func distance(_ first: SIMD3<Float>, _ second: SIMD3<Float>) -> Float {
        simd_distance(first, second)
    }

    private func format(_ value: Double) -> String {
        String(format: "%.2f m", value)
    }

    @objc private func resetPoints() {
        capturedPoints.removeAll()
        completedResult = nil
        sceneView.scene.rootNode.childNodes.forEach { $0.removeFromParentNode() }
        instructionLabel.text = "Aponte para o canto superior esquerdo da parede."
        resultLabel.text = "Marque três cantos da parede para obter largura, altura e área."
        markButton.setTitle("Marcar ponto", for: .normal)
        refreshCenterHit()
    }

    @objc private func cancel() {
        onCancel?()
    }
}
