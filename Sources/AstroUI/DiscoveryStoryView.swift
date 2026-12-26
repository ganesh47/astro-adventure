import AVFoundation
import AstroContent
import AstroGameCore
import SwiftUI

#if canImport(UIKit)
    import UIKit
#elseif canImport(AppKit)
    import AppKit
#endif

struct DiscoveryStoryView: View {
    let destinationName: String
    let ageBand: AgeBand
    let slides: [DiscoverySlide]
    let quizQuestionCount: Int
    let onComplete: () -> Void
    let onBack: () -> Void
    var isPaused = false
    var resumeQuestionLabel: String?

    @State private var selectedIndex = 0
    @AppStorage("astro.narrationEnabled") private var narrationEnabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .title) private var titleSize = 52.0
    @ScaledMetric(relativeTo: .body) private var bodySize = 30.0
    @ScaledMetric(relativeTo: .headline) private var factSize = 26.0
    @State private var narrator = AVSpeechSynthesizer()
    @FocusState private var focusedControl: StoryControl?

    private enum StoryControl: Hashable {
        case header
        case worlds
        case previous
        case narration
        case next
    }

    private var selectedSlide: DiscoverySlide? {
        guard slides.indices.contains(selectedIndex) else { return nil }
        return slides[selectedIndex]
    }

    var body: some View {
        GeometryReader { proxy in
            if let slide = selectedSlide {
                let compact = proxy.size.height < 520

                ScrollViewReader { storyScroll in
                    ScrollView {
                        VStack(alignment: .leading, spacing: compact ? 6 : 0) {
                            focusableStoryHeader(slide: slide, compact: compact)
                            Spacer(minLength: compact ? 4 : 8)
                            storyCopy(slide: slide, compact: compact)
                            storyControls(compact: compact)
                        }
                        .frame(
                            maxWidth: .infinity,
                            minHeight: max(0, proxy.size.height - (compact ? 24 : 92)),
                            alignment: .leading
                        )
                        .padding(.horizontal, compact ? 44 : 64)
                        .padding(.vertical, compact ? 12 : 46)
                        .id("story.top")
                    }
                    .accessibilityIdentifier("story.scroll")
                    .onChange(of: selectedIndex) {
                        #if os(tvOS)
                            var transaction = Transaction(animation: nil)
                            transaction.disablesAnimations = true
                            withTransaction(transaction) {
                                storyScroll.scrollTo("story.top", anchor: .top)
                            }
                        #else
                            storyScroll.scrollTo("story.top", anchor: .top)
                        #endif
                    }
                }
                .background {
                    ZStack {
                        if let image = bundledImage(named: slide.imageName) {
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: proxy.size.width, height: proxy.size.height)
                                .clipped()
                                .id(slide.id)
                                .transition(
                                    reduceMotion
                                        ? .identity : .opacity.combined(with: .scale(scale: 1.025))
                                )
                                .accessibilityHidden(true)
                        } else {
                            Color.black
                        }

                        LinearGradient(
                            stops: [
                                .init(color: .black.opacity(0.14), location: 0),
                                .init(color: .black.opacity(0.18), location: 0.38),
                                .init(color: .black.opacity(0.92), location: 1),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .ignoresSafeArea()
                        .accessibilityHidden(true)

                        LinearGradient(
                            colors: [.black.opacity(0.7), .clear],
                            startPoint: .leading,
                            endPoint: .center
                        )
                        .ignoresSafeArea()
                        .accessibilityHidden(true)

                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.45), value: selectedIndex)
                .onAppear {
                    #if os(tvOS)
                        focusedControl = .header
                    #else
                        focusedControl = .next
                    #endif
                    speakCurrentSlide()
                }
                .onChange(of: selectedIndex) {
                    speakCurrentSlide()
                }
                .onChange(of: narrationEnabled) {
                    if narrationEnabled {
                        speakCurrentSlide()
                    } else {
                        narrator.stopSpeaking(at: .immediate)
                    }
                }
                .onChange(of: voiceOverEnabled) {
                    speakCurrentSlide()
                }
                .onDisappear {
                    narrator.stopSpeaking(at: .immediate)
                }
            } else {
                ContentUnavailableView(
                    "Discovery story unavailable",
                    systemImage: "photo.on.rectangle.angled"
                )
            }
        }
        .onChange(of: isPaused) {
            #if os(tvOS)
                if !isPaused, scenePhase == .active { focusedControl = .header }
            #endif
            speakCurrentSlide()
        }
        .onChange(of: scenePhase) {
            #if os(tvOS)
                if scenePhase == .active, !isPaused { focusedControl = .header }
            #endif
            speakCurrentSlide()
        }
        .preferredColorScheme(.dark)
        #if os(tvOS)
            .defaultFocus($focusedControl, .header)
        #endif
    }

    @ViewBuilder private func focusableStoryHeader(slide: DiscoverySlide, compact: Bool)
        -> some View
    {
        #if os(tvOS)
            storyHeader(slide: slide, compact: compact)
                .focusable(!isPaused && scenePhase == .active)
                .focused($focusedControl, equals: .header)
                .accessibilityIdentifier("story.header")
        #else
            storyHeader(slide: slide, compact: compact)
        #endif
    }

    private func storyHeader(slide: DiscoverySlide, compact: Bool) -> some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top))
        return layout {
            VStack(alignment: .leading, spacing: compact ? 2 : 8) {
                Label(
                    "DISCOVERY SCAN · \(destinationName.uppercased())",
                    systemImage: "rectangle.stack.fill"
                )
                .font((compact ? Font.caption : Font.headline).weight(.black))
                .tracking(compact ? 1.2 : 1.8)
                Text("\(ageBand.modeName) · \(ageBand.displayName)")
                    .font((compact ? Font.caption2 : Font.subheadline).weight(.semibold))
                    .foregroundStyle(.white.opacity(0.76))
            }
            .padding(.horizontal, compact ? 10 : 18)
            .padding(.vertical, compact ? 7 : 14)
            .background(
                .black.opacity(0.5),
                in: RoundedRectangle(cornerRadius: compact ? 12 : 18, style: .continuous)
            )

            if !dynamicTypeSize.isAccessibilitySize { Spacer() }

            HStack(spacing: compact ? 5 : 10) {
                ForEach(slides.indices, id: \.self) { index in
                    Capsule()
                        .fill(index == selectedIndex ? Color.cyan : Color.white.opacity(0.35))
                        .frame(
                            width: index == selectedIndex
                                ? (compact ? 24 : 42) : (compact ? 12 : 20),
                            height: compact ? 5 : 8
                        )
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Flashcard progress")
            .accessibilityValue("Card \(selectedIndex + 1) of \(slides.count)")
            .accessibilityIdentifier("story.progress")
        }
    }

    private func storyCopy(slide: DiscoverySlide, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 14) {
            Text(slide.title)
                .accessibilityIdentifier("story.title")
                .accessibilityAddTraits(.isHeader)
                .font(
                    .system(
                        size: titleSize * (compact ? 30.0 / 52 : 1), weight: .bold,
                        design: .rounded)
                )
                .fixedSize(horizontal: false, vertical: true)

            storyDetails(slide: slide, compact: compact)
        }
        .foregroundStyle(.white)
        .padding(compact ? 14 : 24)
        .background(
            .black.opacity(0.86),
            in: RoundedRectangle(cornerRadius: compact ? 16 : 24, style: .continuous)
        )
        .padding(.vertical, compact ? 8 : 18)
        .padding(.bottom, compact ? 4 : 10)
    }

    private func storyDetails(slide: DiscoverySlide, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 14) {
            Text(slide.body)
                .font(
                    .system(
                        size: bodySize * (compact ? 17.0 / 30 : 1), weight: .medium,
                        design: .rounded)
                )
                .foregroundStyle(.white.opacity(0.94))
                .lineSpacing(compact ? 1 : 5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 1120, alignment: .leading)

            let factsLayout =
                dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(spacing: compact ? 8 : 14))
            factsLayout {
                ForEach(Array(slide.facts.enumerated()), id: \.offset) { _, fact in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(fact.value)
                            .font(
                                .system(
                                    size: factSize * (compact ? 17.0 / 26 : 1),
                                    weight: .black,
                                    design: .rounded
                                )
                            )
                            .foregroundStyle(.yellow)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(fact.label.uppercased())
                            .font((compact ? Font.caption2 : Font.caption).weight(.bold))
                            .tracking(0.8)
                            .foregroundStyle(.white.opacity(0.78))
                    }
                    .padding(.horizontal, compact ? 10 : 18)
                    .padding(.vertical, compact ? 5 : 10)
                    .background(.black.opacity(0.58), in: Capsule())
                    .overlay { Capsule().stroke(.yellow.opacity(0.48), lineWidth: 2) }
                }
            }

            Text("\(slide.credit) · \(slide.sourceID)")
                .font((compact ? Font.caption2 : Font.footnote).weight(.medium))
                .foregroundStyle(.white.opacity(0.68))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, compact ? 0 : 4)
        }
        .accessibilityElement(children: .combine)
    }

    private func storyControls(compact: Bool) -> some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            : AnyLayout(HStackLayout(spacing: compact ? 8 : 18))
        return layout {
            Button {
                narrator.stopSpeaking(at: .immediate)
                onBack()
            } label: {
                Label("Worlds", systemImage: "globe.americas.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(compact ? .small : .large)
            .focused($focusedControl, equals: .worlds)

            Button {
                showPreviousSlide()
            } label: {
                Label(compact ? "Back" : "Previous", systemImage: "chevron.left")
            }
            .buttonStyle(.bordered)
            .controlSize(compact ? .small : .large)
            .disabled(selectedIndex == 0)
            .focused($focusedControl, equals: .previous)
            .accessibilityIdentifier("story.previous")

            Button {
                narrationEnabled.toggle()
            } label: {
                Label(
                    compact
                        ? (narrationEnabled ? "Sound On" : "Sound Off")
                        : (narrationEnabled ? "Narration On" : "Narration Off"),
                    systemImage: narrationEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill"
                )
            }
            .buttonStyle(.bordered)
            .controlSize(compact ? .small : .large)
            .focused($focusedControl, equals: .narration)
            .accessibilityHint("Turns automatic spoken descriptions on or off")

            if !dynamicTypeSize.isAccessibilitySize { Spacer() }

            Text(
                compact
                    ? "\(selectedIndex + 1)/\(slides.count)"
                    : "CARD \(selectedIndex + 1) OF \(slides.count)"
            )
            .font((compact ? Font.caption : Font.headline).monospacedDigit())
            .foregroundStyle(.white.opacity(0.78))

            Button {
                showNextSlideOrComplete()
            } label: {
                Label(
                    selectedIndex == slides.count - 1
                        ? (resumeQuestionLabel
                            ?? (compact
                                ? "Start Quiz" : "Start \(quizQuestionCount)-Question Quiz"))
                        : (compact ? "Next" : "Next Card"),
                    systemImage: selectedIndex == slides.count - 1
                        ? "gamecontroller.fill"
                        : "chevron.right"
                )
            }
            .buttonStyle(.borderedProminent).touchProminentContrast()
            .controlSize(compact ? .small : .large)
            .focused($focusedControl, equals: .next)
            .accessibilityIdentifier("story.next")
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func showPreviousSlide() {
        guard selectedIndex > 0 else { return }
        selectedIndex -= 1
        #if os(tvOS)
            focusedControl = .header
        #else
            focusedControl = selectedIndex == 0 ? .next : .previous
        #endif
    }

    private func showNextSlideOrComplete() {
        guard selectedIndex < slides.count - 1 else {
            narrator.stopSpeaking(at: .immediate)
            onComplete()
            return
        }
        selectedIndex += 1
        #if os(tvOS)
            focusedControl = .header
        #else
            focusedControl = .next
        #endif
    }

    private func speakCurrentSlide() {
        narrator.stopSpeaking(at: .immediate)
        guard scenePhase == .active, narrationEnabled, !isPaused, !voiceOverEnabled,
            let slide = selectedSlide
        else {
            return
        }

        let utterance = AVSpeechUtterance(string: slide.narration)
        utterance.rate = ageBand == .ages4To6 ? 0.43 : 0.48
        utterance.pitchMultiplier = 1.03
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        narrator.speak(utterance)
    }

    private func bundledImage(named name: String) -> Image? {
        guard let url = Bundle.module.url(forResource: name, withExtension: "jpg") else {
            return nil
        }

        #if canImport(UIKit)
            guard let image = UIImage(contentsOfFile: url.path) else { return nil }
            return Image(uiImage: image)
        #elseif canImport(AppKit)
            guard let image = NSImage(contentsOf: url) else { return nil }
            return Image(nsImage: image)
        #else
            return nil
        #endif
    }
}
