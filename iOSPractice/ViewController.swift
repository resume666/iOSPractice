//
//  ViewController.swift
//  iOSPractice
//
//  Created by 施昶澤 on 2026/11/26.
//

import UIKit
import SwiftUI
import CoreData
import CryptoKit
import Security
import UserNotifications

// iOSPractice｜正式前30項中的22項整合組
//
// 第一階段：整合、執行、產生結果、上傳 GitHub
// 第二階段：完整測試與企業 L1/L2/L3 驗收
//
// 正式項次：
// 01 Swift
// 02 UIKit / Auto Layout
// 03 SwiftUI
// 04 UI / UX
// 05 iOS SDK / Lifecycle
// 06 Objective-C
// 07 REST API / URLSession
// 08 JSON / Codable / HTTP
// 09 API 錯誤處理 / 重試
// 10 Swift Concurrency
// 11 MVVM / Clean Architecture
// 12 OOP / Protocol / DI / Repository
// 13 既有專案閱讀與維護
// 17 Debug / Crash 修復
// 18 Instruments / 效能優化
// 23 SPM / CocoaPods / SDK
// 24 Push Notification
// 25 App Security / 身份驗證
// 26 Core Data / SQLite
// 27 技術文件 / Tech Spec
// 28 AI 輔助開發 / Code Review
// 30 WebSocket / Socket
//
// 注意：需要獨立工具驗證的項目不冒充成功。

// MARK: - 01 Swift 核心語言（L3）
// 安全金額計算、錯誤資料、整數溢位。

private enum CartError: Error {
    case invalid
    case overflow
}

private struct Cart {

    func total(
        _ items: [(price: Int, quantity: Int)]
    ) throws -> Int {

        var sum = 0

        for item in items {

            guard item.price >= 0,
                  item.quantity > 0 else {
                throw CartError.invalid
            }

            let (amount, badMultiply) =
                item.price.multipliedReportingOverflow(
                    by: item.quantity
                )

            let (next, badAdd) =
                sum.addingReportingOverflow(amount)

            guard !badMultiply, !badAdd else {
                throw CartError.overflow
            }

            sum = next
        }

        return sum
    }
}

// MARK: - 08 JSON／Codable／HTTP（L2）

private struct Post: Codable, Equatable {

    let userId: Int
    let id: Int
    let title: String
    let body: String
}

// MARK: - 09 API 錯誤處理／重試（L2）

private enum APIError: LocalizedError {

    case invalidHTTP
    case status(Int)
    case temporary

    var errorDescription: String? {

        switch self {

        case .invalidHTTP:
            return "非 HTTP 回應"

        case .status(let code):
            return "HTTP \(code)"

        case .temporary:
            return "模擬暫時故障"
        }
    }
}

private func retry<T>(
    attempts: Int = 2,
    work: () async throws -> T
) async throws -> T {

    for index in 0..<attempts {

        do {
            return try await work()

        } catch {

            let temporary: Bool

            if case APIError.temporary = error {
                temporary = true

            } else if case APIError.status(let code) = error {
                temporary = code == 429 || code >= 500

            } else if let e = error as? URLError {

                temporary = [
                    .timedOut,
                    .networkConnectionLost,
                    .cannotConnectToHost
                ].contains(e.code)

            } else {
                temporary = false
            }

            guard temporary,
                  index + 1 < attempts,
                  !Task.isCancelled else {
                throw error
            }

            try await Task.sleep(
                nanoseconds: 200_000_000
            )
        }
    }

    throw APIError.temporary
}

// MARK: - 11 MVVM／Clean Architecture（L3）
// MARK: - 12 OOP／Protocol／DI／Repository（L2）
// 第一階段：基本分層與依賴注入。

private protocol PostRepository {

    func fetch() async throws -> Post
}

// MARK: - 07 RESTful API／URLSession（L3）

private struct RemotePostRepository: PostRepository {

    func fetch() async throws -> Post {

        try await retry {

            var request = URLRequest(
                url: URL(
                    string:
                    "https://jsonplaceholder.typicode.com/posts/1"
                )!
            )

            request.timeoutInterval = 12

            let (data, response) =
                try await URLSession.shared.data(
                    for: request
                )

            guard let code =
                    (response as? HTTPURLResponse)?.statusCode else {
                throw APIError.invalidHTTP
            }

            guard code == 200 else {
                throw APIError.status(code)
            }

            return try JSONDecoder().decode(
                Post.self,
                from: data
            )
        }
    }
}

// MARK: - 12 Mock Repository / Dependency Injection

private struct MockPostRepository: PostRepository {

    func fetch() async throws -> Post {

        Post(
            userId: 1,
            id: 8,
            title: "Mock OK",
            body: "Local"
        )
    }
}

// MARK: - 11 MVVM：ViewModel

@MainActor
private final class PostViewModel {

    private let repository: any PostRepository

    init(repository: any PostRepository) {
        self.repository = repository
    }

    func load() async throws -> Post {
        try await repository.fetch()
    }
}

// MARK: - 03 SwiftUI（L2）
// @State / UIHostingController

private struct CounterView: View {

    @State private var count = 0

    var body: some View {

        HStack {

            Text("03 SwiftUI @State：\(count)")

            Spacer()

            Button("+1") {
                count += 1
            }
            .accessibilityIdentifier("swiftUIPlus")
        }
        .padding(10)
    }
}

// MARK: - 10 Swift Concurrency（L2）
// actor 保護共享資料。

private actor SafeCount {

    private var value = 0

    func add() {
        value += 1
    }

    func read() -> Int {
        value
    }
}

// MARK: - 22 項整合主畫面

@MainActor
final class ViewController: UIViewController {

    // MARK: - 正式企業核心項次

    private let items: [(Int, String)] = [

        (1, "Swift 核心語言"),
        (2, "UIKit／Auto Layout"),
        (3, "SwiftUI"),
        (4, "UI／UX 介面實作"),
        (5, "iOS SDK／Lifecycle"),
        (6, "Objective-C"),
        (7, "RESTful API／URLSession"),
        (8, "JSON／Codable／HTTP"),
        (9, "API 錯誤處理／重試"),
        (10, "Swift Concurrency"),
        (11, "MVVM／Clean Architecture"),
        (12, "OOP／Protocol／DI／Repository"),
        (13, "既有專案閱讀與維護"),
        (17, "Debug／Crash 修復"),
        (18, "Instruments／效能優化"),
        (23, "SPM／CocoaPods／第三方 SDK"),
        (24, "Push Notification"),
        (25, "App Security／身份驗證"),
        (26, "Core Data／SQLite"),
        (27, "技術文件／Tech Spec"),
        (28, "AI 輔助開發／Code Review"),
        (30, "WebSocket／Socket 基礎")
    ]

    // MARK: - 執行結果資料

    private var lines: [Int: UILabel] = [:]

    private var outcomes: [Int: (String, String)] = [:]

    private let summary = UILabel()

    private var didStart = false
    private var tapCount = 0

    // MARK: - 05 iOS SDK / App Lifecycle

    override func viewDidLoad() {

        super.viewDidLoad()

        startPractice()
    }

    override func viewDidAppear(_ animated: Bool) {

        super.viewDidAppear(animated)

        result(
            5,
            true,
            "viewDidLoad / viewDidAppear 已觸發；背景切換另驗"
        )
    }

    // MARK: - 報告儲存目錄

    private var documents: URL {

        FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0]
    }

    // MARK: - 04 UI／UX 共用 UILabel

    private func makeLabel(
        _ string: String
    ) -> UILabel {

        let label = UILabel()

        label.text = string
        label.numberOfLines = 0

        label.font = .preferredFont(
            forTextStyle: .subheadline
        )

        label.adjustsFontForContentSizeCategory = true

        return label
    }

    // MARK: - 記錄正式項次的執行結果

    private func result(
        _ n: Int,
        _ pass: Bool?,
        _ note: String
    ) {

        let state = pass.map {
            $0 ? "成功" : "失敗"
        } ?? "需獨立驗證"

        outcomes[n] = (state, note)

        let title = items.first {
            $0.0 == n
        }?.1 ?? ""

        let prefix = pass.map {
            $0 ? "✅" : "❌"
        } ?? "⏭"

        let line =
            "\(prefix) " +
            "\(String(format: "%02d", n)) " +
            "\(title)：\(state)｜\(note)"

        lines[n]?.text = line

        print(line)

        saveReport()
    }

    // MARK: - 自動產生 IntegratedResult.txt

    private func saveReport() {

        let finished = outcomes.count

        let ok = outcomes.values.filter {
            $0.0 == "成功"
        }.count

        let fail = outcomes.values.filter {
            $0.0 == "失敗"
        }.count

        let manual = outcomes.values.filter {
            $0.0 == "需獨立驗證"
        }.count

        summary.text =
            "已取得結果 \(finished)/22｜" +
            "成功 \(ok)｜" +
            "失敗 \(fail)｜" +
            "另驗 \(manual)"

        let body = items.map { id, title in

            if let found = outcomes[id] {

                return
                    "\(String(format: "%02d", id)) " +
                    "\(title)：\(found.0)｜\(found.1)"
            }

            return
                "\(String(format: "%02d", id)) " +
                "\(title)：等待執行"

        }.joined(separator: "\n")

        let report =
            "iOSPractice｜30家企業前30項中的22項整合組\n" +
            "第一階段執行結果，不等於完整企業驗收\n" +
            "\(summary.text ?? "")\n\n\(body)\n"

        do {

            try report.write(
                to: documents.appendingPathComponent(
                    "IntegratedResult.txt"
                ),
                atomically: true,
                encoding: .utf8
            )

        } catch {

            print(
                "執行報告寫入失敗：\(error)"
            )
        }
    }

    // MARK: - 第一階段整合執行入口

    private func startPractice() {

        guard !didStart else {
            return
        }

        didStart = true

        view.backgroundColor = .systemBackground

        // MARK: - 02 UIKit / Auto Layout

        let scroll = UIScrollView()

        scroll.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scroll)

        let stack = UIStackView()

        stack.axis = .vertical
        stack.spacing = 10

        stack.translatesAutoresizingMaskIntoConstraints = false

        scroll.addSubview(stack)

        NSLayoutConstraint.activate([

            scroll.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor
            ),

            scroll.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor
            ),

            scroll.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            scroll.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            stack.topAnchor.constraint(
                equalTo: scroll.contentLayoutGuide.topAnchor,
                constant: 12
            ),

            stack.bottomAnchor.constraint(
                equalTo: scroll.contentLayoutGuide.bottomAnchor,
                constant: -12
            ),

            stack.leadingAnchor.constraint(
                equalTo: scroll.contentLayoutGuide.leadingAnchor,
                constant: 12
            ),

            stack.trailingAnchor.constraint(
                equalTo: scroll.contentLayoutGuide.trailingAnchor,
                constant: -12
            ),

            stack.widthAnchor.constraint(
                equalTo: scroll.frameLayoutGuide.widthAnchor,
                constant: -24
            )
        ])

        // MARK: - 04 UI / UX

        let header = makeLabel(
            "iOSPractice｜22項企業核心整合執行"
        )

        header.font = .preferredFont(
            forTextStyle: .title2
        )

        header.accessibilityTraits.insert(.header)

        stack.addArrangedSubview(header)

        summary.numberOfLines = 0

        stack.addArrangedSubview(summary)

        // MARK: - 03 SwiftUI 整合

        let hosting = UIHostingController(
            rootView: CounterView()
        )

        addChild(hosting)

        stack.addArrangedSubview(hosting.view)

        hosting.view.heightAnchor.constraint(
            equalToConstant: 58
        ).isActive = true

        hosting.didMove(toParent: self)

        // MARK: - 02 / 04 UIKit 按鈕互動

        let button = UIButton(type: .system)

        button.setTitle(
            "UIKit 按鈕：點一下",
            for: .normal
        )

        button.accessibilityIdentifier = "practiceButton"

        button.addAction(
            UIAction { [weak self, weak button] _ in

                guard let self else {
                    return
                }

                self.tapCount += 1

                button?.setTitle(
                    "UIKit 已點擊 \(self.tapCount) 次",
                    for: .normal
                )
            },
            for: .touchUpInside
        )

        stack.addArrangedSubview(button)

        // MARK: - 建立22項結果顯示欄位

        for (id, name) in items {

            let line = makeLabel(
                "⏳ \(String(format: "%02d", id)) " +
                "\(name)：等待執行"
            )

            line.accessibilityIdentifier = "practice_\(id)"

            lines[id] = line

            stack.addArrangedSubview(line)
        }

        saveReport()

        // MARK: - 01 Swift 核心語言
        // 正常計算、錯誤輸入、整數溢位。

        do {

            let cart = Cart()

            let amount = try cart.total([
                (100, 2),
                (50, 3)
            ])

            var rejectsInvalid = false
            var rejectsOverflow = false

            do {

                _ = try cart.total([
                    (-1, 1)
                ])

            } catch CartError.invalid {

                rejectsInvalid = true
            }

            do {

                _ = try cart.total([
                    (Int.max, 2)
                ])

            } catch CartError.overflow {

                rejectsOverflow = true
            }

            result(
                1,
                amount == 350 &&
                rejectsInvalid &&
                rejectsOverflow,
                "購物車安全計算、邊界值；L3需求變更留後續"
            )

        } catch {

            result(
                1,
                false,
                "\(error)"
            )
        }

        // MARK: - 02 UIKit / Auto Layout
        // 檢查 ScrollView 和 StackView 的約束是否已啟用。

        let scrollConstraints = view.constraints.filter { constraint in
            constraint.isActive &&
            ((constraint.firstItem as? UIView) === scroll ||
             (constraint.secondItem as? UIView) === scroll)
        }

        let stackConstraints = scroll.constraints.filter { constraint in
            constraint.isActive &&
            ((constraint.firstItem as? UIView) === stack ||
             (constraint.secondItem as? UIView) === stack)
        }

        result(
            2,
            scroll.superview === view &&
            stack.superview === scroll &&
            scrollConstraints.count >= 4 &&
            stackConstraints.count >= 5,
            "Auto Layout 外層4項、內容5項約束已啟用；多尺寸待目視"
        )

        // MARK: - 03 SwiftUI

        result(
            3,
            hosting.parent === self,
            "SwiftUI Hosting已建立；+1互動另驗"
        )

        // MARK: - 04 UI／UX

        result(
            4,
            header.adjustsFontForContentSizeCategory &&
            button.accessibilityIdentifier == "practiceButton",
            "Dynamic Type、Accessibility基礎"
        )

        // MARK: - 06 Objective-C（L2）
        // 確認 Runtime 存在。
        // 真正 Objective-C 程式仍需獨立驗證。

        let objcAvailable = NSClassFromString(
            "NSDateFormatter"
        ) != nil

        result(
            6,
            nil,
            "Objective-C Runtime：\(objcAvailable)；.m及橋接另驗"
        )

        // MARK: - 08 JSON / Codable

        let sample = Post(
            userId: 1,
            id: 1,
            title: "Demo",
            body: "JSON"
        )

        do {

            let data = try JSONEncoder().encode(
                sample
            )

            let restored = try JSONDecoder().decode(
                Post.self,
                from: data
            )

            result(
                8,
                restored == sample,
                "JSON編碼與解碼"
            )

        } catch {

            result(
                8,
                false,
                "\(error)"
            )
        }

        // MARK: - 13 既有專案閱讀與維護（L2）
        // 安全計算回歸示範。
        // 實際維護修改歷程後續驗證。

        let safeOldValue = try? Cart().total([
            (10, 3)
        ])

        result(
            13,
            safeOldValue == 30,
            "安全計算回歸檢查；實際修改紀錄另驗"
        )

        // MARK: - 17 Debug / Crash 修復（L3）
        // 避免陣列越界，實際除錯另外操作。

        let values = [1, 2, 3]
        let index = 8

        let safeValue =
            values.indices.contains(index)
            ? values[index]
            : nil

        result(
            17,
            nil,
            "越界防護示範：\(safeValue == nil)；Crash及斷點另驗"
        )

        // MARK: - 18 Instruments / 效能優化（L3）
        // 計算執行時間。
        // Instruments 正式分析另做。

        let tick = CFAbsoluteTimeGetCurrent()

        let sorted = Array(
            (0..<5000).reversed()
        ).sorted()

        let elapsedMS =
            (CFAbsoluteTimeGetCurrent() - tick) * 1000

        result(
            18,
            nil,
            String(
                format:
                    "運算正確=%@，%.2f ms；Instruments另驗",
                sorted.first == 0 ? "是" : "否",
                elapsedMS
            )
        )

        // MARK: - 23 SPM / CocoaPods / 第三方 SDK（L2）
        // 原有套件設定需要於 Xcode 獨立確認。

        result(
            23,
            nil,
            "檢查現有Package Dependencies／Pods及SDK"
        )

        // MARK: - 28 AI 輔助開發 / Code Review（L2）

        result(
            28,
            nil,
            "檢查強制解包、錯誤處理、隱私及Git Diff；審查證據另補"
        )

        // MARK: - 27 技術文件 / Tech Spec（L2）

        let spec = """
        # iOSPractice 第一階段 Tech Spec

        ## 目的
        30家企業職缺前30項中的22項整合組。

        ## 架構
        UIKit / SwiftUI
        → ViewModel
        → Repository
        → URLSession

        ## API
        JSONPlaceholder REST API

        ## 錯誤處理
        HTTP狀態檢查
        暫時性錯誤重試
        JSON解碼失敗處理

        ## 資料安全
        Keychain只使用測試資料。

        ## 本機資料
        Core Data / SQLite

        ## 注意
        Objective-C、Debug、Instruments、
        SPM、APNs、AI Code Review
        仍需要實際操作及驗收。

        ## 結論
        本報告只記錄第一階段執行結果。
        不等於企業L1/L2/L3完整驗收。
        """

        do {

            let url = documents.appendingPathComponent(
                "TechSpec.md"
            )

            try spec.write(
                to: url,
                atomically: true,
                encoding: .utf8
            )

            result(
                27,
                FileManager.default.fileExists(
                    atPath: url.path
                ),
                "TechSpec.md初稿已輸出"
            )

        } catch {

            result(
                27,
                false,
                "\(error)"
            )
        }

        // MARK: - 24 Push Notification（L2）
        // 讀取通知權限設定，不冒充 APNs 發送成功。

        UNUserNotificationCenter.current()
            .getNotificationSettings { [weak self] settings in

                Task { @MainActor in

                    self?.result(
                        24,
                        nil,
                        "通知權限狀態：\(settings.authorizationStatus.rawValue)；APNs另驗"
                    )
                }
            }

        // MARK: - 非同步整合執行

        Task { @MainActor in
            await runAsync()
        }
    }

    // MARK: - 07 / 09 / 10 / 11 / 12 / 25 / 26 / 30
    // 非同步整合執行

    private func runAsync() async {

        // MARK: - 09 API 錯誤處理／重試

        do {

            var attempts = 0

            let answer = try await retry {

                attempts += 1

                if attempts == 1 {
                    throw APIError.temporary
                }

                return 42
            }

            result(
                9,
                answer == 42 && attempts == 2,
                "第一次模擬失敗，第二次成功"
            )

        } catch {

            result(
                9,
                false,
                "\(error)"
            )
        }

        // MARK: - 10 Swift Concurrency
        // TaskGroup + actor

        let total = await withTaskGroup(
            of: Int.self,
            returning: Int.self
        ) { group in

            for number in 1...4 {

                group.addTask {
                    number * number
                }
            }

            var sum = 0

            for await part in group {
                sum += part
            }

            return sum
        }

        let counter = SafeCount()

        await withTaskGroup(
            of: Void.self
        ) { group in

            for _ in 0..<10 {

                group.addTask {
                    await counter.add()
                }
            }
        }

        let actorCount = await counter.read()

        result(
            10,
            total == 30 && actorCount == 10,
            "TaskGroup與actor並行處理"
        )

        // MARK: - 11 MVVM / Clean Architecture
        // MARK: - 12 Protocol / DI / Repository

        do {

            let mock = try await PostViewModel(
                repository: MockPostRepository()
            ).load()

            result(
                11,
                mock.title == "Mock OK",
                "MVVM基本分層；完整Clean Architecture後續驗收"
            )

            result(
                12,
                mock.id == 8,
                "Protocol、Repository、Mock依賴注入"
            )

        } catch {

            result(
                11,
                false,
                "\(error)"
            )

            result(
                12,
                false,
                "\(error)"
            )
        }

        // MARK: - 25 App Security / 身份驗證（L2）
        // Keychain與SHA256基礎。
        // 真正登入身份驗證另外完成。

        let digest = SHA256.hash(
            data: Data("abc".utf8)
        )
        .map {
            String(format: "%02x", $0)
        }
        .joined()

        let known =
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"

        result(
            25,
            checkKeychain() && digest == known,
            "Keychain、SHA256；實際身份驗證另驗"
        )

        // MARK: - 26 Core Data / SQLite（L1）

        do {

            let passed = try await checkCoreData()

            result(
                26,
                passed,
                "SQLite資料寫入與查詢"
            )

        } catch {

            result(
                26,
                false,
                "\(error)"
            )
        }

        // MARK: - 07 RESTful API / URLSession（L3）

        do {

            let post = try await PostViewModel(
                repository: RemotePostRepository()
            ).load()

            result(
                7,
                post.id == 1 && !post.title.isEmpty,
                "HTTP GET、JSON；L3完整測試後續驗收"
            )

        } catch {

            result(
                7,
                false,
                "\(error.localizedDescription)"
            )
        }

        // MARK: - 30 WebSocket / Socket（L1）

        do {

            let echo = try await checkWebSocket()

            result(
                30,
                echo,
                "WebSocket已收到Echo原文"
            )

        } catch {

            result(
                30,
                false,
                "\(error.localizedDescription)"
            )
        }
    }

    // MARK: - 25 Keychain

    private func checkKeychain() -> Bool {

        let query: [String: Any] = [

            kSecClass as String:
                kSecClassGenericPassword,

            kSecAttrService as String:
                "resume666.iOSPractice.demo",

            kSecAttrAccount as String:
                "temporary"
        ]

        SecItemDelete(query as CFDictionary)

        defer {
            SecItemDelete(query as CFDictionary)
        }

        let expected = Data(
            "sample-only".utf8
        )

        var add = query

        add[kSecValueData as String] = expected

        guard SecItemAdd(
            add as CFDictionary,
            nil
        ) == errSecSuccess else {
            return false
        }

        var read = query

        read[kSecReturnData as String] = true

        read[kSecMatchLimit as String] =
            kSecMatchLimitOne

        var value: CFTypeRef?

        return SecItemCopyMatching(
            read as CFDictionary,
            &value
        ) == errSecSuccess &&
        (value as? Data) == expected
    }

    // MARK: - 26 Core Data / SQLite
    // 以程式建立Model，不新增xcdatamodeld檔案。

    private func checkCoreData() async throws -> Bool {

        let entity = NSEntityDescription()

        entity.name = "IntegratedRecord"

        entity.managedObjectClassName =
            NSStringFromClass(NSManagedObject.self)

        let attribute = NSAttributeDescription()

        attribute.name = "value"

        attribute.attributeType = .stringAttributeType

        attribute.isOptional = false

        entity.properties = [attribute]

        let model = NSManagedObjectModel()

        model.entities = [entity]

        let container = NSPersistentContainer(
            name: "IntegratedDB",
            managedObjectModel: model
        )

        let database = documents.appendingPathComponent(
            "IntegratedDB.sqlite"
        )

        container.persistentStoreDescriptions = [
            NSPersistentStoreDescription(
                url: database
            )
        ]

        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<Void, Error>) in

            container.loadPersistentStores { _, error in

                if let error {

                    continuation.resume(
                        throwing: error
                    )

                } else {

                    continuation.resume()
                }
            }
        }

        let context = container.viewContext

        let nonce = UUID().uuidString

        let record = NSManagedObject(
            entity: entity,
            insertInto: context
        )

        record.setValue(
            nonce,
            forKey: "value"
        )

        try context.save()

        let request = NSFetchRequest<NSManagedObject>(
            entityName: "IntegratedRecord"
        )

        request.predicate = NSPredicate(
            format: "value == %@",
            nonce
        )

        return try context.count(
            for: request
        ) == 1
    }

    // MARK: - 30 WebSocket / Socket
    // 真正送出文字並確認Echo回傳。

    private func checkWebSocket() async throws -> Bool {

        let url = URL(
            string: "wss://ws.postman-echo.com/raw"
        )!

        let socket = URLSession.shared.webSocketTask(
            with: url
        )

        socket.resume()

        // 最多等待約8秒，避免無限等待。

        let timeout = Task {

            try? await Task.sleep(
                nanoseconds: 8_000_000_000
            )

            socket.cancel(
                with: .goingAway,
                reason: nil
            )
        }

        defer {

            timeout.cancel()

            socket.cancel(
                with: .normalClosure,
                reason: nil
            )
        }

        let token = "Practice-\(UUID().uuidString)"

        try await socket.send(
            .string(token)
        )

        for _ in 0..<5 {

            let response = try await socket.receive()

            if case .string(let value) = response,
               value == token {
                return true
            }
        }

        return false
    }
}
