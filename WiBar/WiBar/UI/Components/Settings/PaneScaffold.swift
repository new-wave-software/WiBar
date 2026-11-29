import SwiftUI

/// Shared scaffold for a settings detail pane: a bold localized title, an
/// optional header (the Bar pane's live preview) and a grouped form whose
/// sections float on the window background.
struct PaneScaffold<Header: View, Content: View>: View {
    let title: String
    @ViewBuilder var header: Header
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.title2.bold())
                .padding(.horizontal, 20)
                .padding(.top, 4)
            header
                .padding(.horizontal, 20)
                .padding(.top, 12)
            Form {
                content
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
        }
    }
}

extension PaneScaffold where Header == EmptyView {
    init(title: String, @ViewBuilder content: () -> Content) {
        self.init(title: title, header: { EmptyView() }, content: content)
    }
}

#if DEBUG
#Preview {
    PaneScaffold(title: "Example pane") {
        Section {
            Toggle("A toggle", isOn: .constant(true))
            Picker("A picker", selection: .constant(0)) {
                Text("First").tag(0)
                Text("Second").tag(1)
            }
        }
    }
    .frame(width: 488, height: 300)
}
#endif
