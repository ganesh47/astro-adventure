import AstroGameCore
import AstroWorld
import SwiftUI

struct DiscoveryPassportView: View {
    let progress: GameProgress
    let adventures: [ExplorationAdventure]
    let safaris: [PhotoSafari]
    let lessons: [DestinationLesson]
    let onClose: () -> Void
    @State private var selectedPhoto: PhotoSafariStop?
    @FocusState private var focusedPhotoID: String?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if os(tvOS)
        @ScaledMetric(relativeTo: .headline) private var photoTitleHeight: CGFloat = 130
    #else
        @ScaledMetric(relativeTo: .headline) private var photoTitleHeight: CGFloat = 64
    #endif

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 550
            VStack(alignment: .leading, spacing: compact ? 12 : 24) {
                let headerLayout =
                    dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                    : AnyLayout(HStackLayout())
                headerLayout {
                    Text("Your Discovery Passport")
                        .font(compact ? .title2.bold() : .largeTitle.bold())
                    Spacer()
                    Button("Close Passport", systemImage: "arrow.backward", action: onClose)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("passport.close")
                }
                ScrollView {
                    discoveries(compact: compact)
                }
                .accessibilityIdentifier("passport.scroll")
            }
            .padding(compact ? 18 : 36)
            .frame(maxWidth: 1100)
            .frame(maxWidth: .infinity)
        }
        .background(Color(red: 0.035, green: 0.055, blue: 0.095).ignoresSafeArea())
        .preferredColorScheme(.dark)
        #if os(tvOS)
            .fullScreenCover(item: $selectedPhoto) { photoDetail($0) }
        #else
            .sheet(item: $selectedPhoto) { photoDetail($0) }
        #endif
    }

    private func photoDetail(_ stop: PhotoSafariStop) -> some View {
        GeometryReader { geometry in
            let wide =
                geometry.size.width > geometry.size.height * 1.35
                && !dynamicTypeSize.isAccessibilitySize
            ScrollView {
                let layout =
                    wide
                    ? AnyLayout(HStackLayout(alignment: .center, spacing: 24))
                    : AnyLayout(VStackLayout(spacing: 20))
                layout {
                    if let photo = stop.discoveryPhoto {
                        SpacePhotoImage(photo: photo)
                            .frame(
                                width: wide ? min(500, geometry.size.width * 0.4) : nil,
                                height: wide
                                    ? max(160, geometry.size.height - 40)
                                    : min(400, max(200, geometry.size.height * 0.45))
                            )
                            .accessibilityIdentifier("passport.photo.image")
                        VStack(spacing: 16) {
                            Text(stop.title).font(.title2.bold())
                            Text(stop.fact.text(for: progress.selectedAgeBand)).font(.title3)
                                .accessibilityIdentifier("passport.photo.fact")
                            Text(photo.caption).font(.body)
                            Text(photo.credit).font(.caption)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(24)
                .frame(maxWidth: 1200)
                .frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("passport.photo.scroll")
        }
        .safeAreaInset(edge: .bottom) {
            Button("Back to passport") { selectedPhoto = nil }
                .buttonStyle(.borderedProminent).controlSize(.large)
                .tint(.yellow).foregroundStyle(.black)
                .accessibilityIdentifier("passport.photo.close")
                .padding(.horizontal, 24).padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(Color(red: 0.035, green: 0.055, blue: 0.095))
        }
        .multilineTextAlignment(.center)
        .background(Color(red: 0.035, green: 0.055, blue: 0.095).ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private func discoveries(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 16 : 28) {
            Text("Keep your space photos and discoveries here.")
                .font(compact ? .body : .title3).foregroundStyle(.secondary)
            ForEach(safaris) { safari in
                if progress.explorationCompletions[safari.id] != nil {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("My \(safari.destinationID.capitalized) space photos").font(
                            .title2.bold()
                        )
                        .accessibilityIdentifier("passport.collection.\(safari.destinationID)")
                        LazyVGrid(
                            columns: dynamicTypeSize.isAccessibilitySize
                                ? [GridItem(.flexible())]
                                : [GridItem(.adaptive(minimum: compact ? 220 : 300))],
                            alignment: .leading,
                            spacing: 24
                        ) {
                            ForEach(safari.stops) { stop in
                                if let photo = stop.discoveryPhoto {
                                    Button {
                                        selectedPhoto = stop
                                    } label: {
                                        VStack(spacing: 12) {
                                            SpacePhotoImage(photo: photo)
                                                .frame(height: compact ? 100 : 170)
                                                .clipped()
                                            Text(stop.title)
                                                .font(.headline)
                                                .lineLimit(nil)
                                                .multilineTextAlignment(.center)
                                                .fixedSize(horizontal: false, vertical: true)
                                                .frame(maxWidth: .infinity)
                                                .frame(minHeight: photoTitleHeight, alignment: .top)
                                        }
                                        .frame(maxWidth: .infinity)
                                        #if os(tvOS)
                                            .padding(16)
                                            .foregroundStyle(.white)
                                            .background(
                                                Color(red: 0.075, green: 0.1, blue: 0.16),
                                                in: RoundedRectangle(cornerRadius: 18)
                                            )
                                            .overlay {
                                                RoundedRectangle(cornerRadius: 18)
                                                .stroke(
                                                    focusedPhotoID == stop.id
                                                        ? Color.white : Color.clear,
                                                    lineWidth: 3)
                                            }
                                        #endif
                                    }
                                    #if os(tvOS)
                                        .buttonStyle(.card)
                                    #else
                                        .buttonStyle(.bordered)
                                    #endif
                                    .frame(maxWidth: .infinity)
                                    #if os(tvOS)
                                        .focused($focusedPhotoID, equals: stop.id)
                                    #endif
                                    .accessibilityLabel(stop.title)
                                    .accessibilityIdentifier("passport.photo.\(stop.id)")
                                }
                            }
                        }
                        #if os(tvOS)
                            .padding(.horizontal, 16)
                        #endif
                    }
                }
            }
            ForEach(adventures) { adventure in
                if let completion = progress.explorationCompletions[adventure.id] {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(adventure.postcardTitle).font(.title2.bold())
                        DiscoveryPostcardView(adventure: adventure, cursor: completion.postcard)
                            .frame(height: compact ? 180 : 280)
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                        ForEach(adventure.goals) { goal in
                            Label(goal.title, systemImage: "sparkles")
                                .font(.headline)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("passport.postcard.\(adventure.destinationID)")
                }
            }
            if progress.explorationCompletions.isEmpty {
                Label(
                    "Your first space-photo collection is waiting to be discovered.",
                    systemImage: "camera.fill"
                )
                .font(.headline)
            }
            Text("World stamps").font(.title2.bold())
            if !lessons.contains(where: { progress.destinations[$0.id]?.isQuizCompleted == true }) {
                Text("Your world stamps appear here as you complete adventures.")
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: stampMinimumWidth))],
                alignment: .leading, spacing: 20
            ) {
                ForEach(lessons) { lesson in
                    if progress.destinations[lesson.id]?.isQuizCompleted == true {
                        Label(lesson.displayName, systemImage: "checkmark.seal.fill")
                            .font(.headline).foregroundStyle(.yellow)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Text(
                "All earlier mission badges and discoveries are kept in More missions and films."
            )
            .font(.body).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var stampMinimumWidth: CGFloat {
        #if os(tvOS)
            400
        #else
            200
        #endif
    }
}
