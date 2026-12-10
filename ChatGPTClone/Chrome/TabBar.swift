import SwiftUI

/// Home, Dot and More under the composer. The grey pill slides to the tab picked.
///
/// Centres 86 pt apart and a 66 × 42 pt pill, measured on the reference.
struct TabBar: View {
    @Binding var tab: AppTab

    @Namespace private var pill

    var body: some View {
        HStack(spacing: 20) {
            ForEach(AppTab.allCases) { item in
                Button {
                    withAnimation(Theme.chromeSpring) { tab = item }
                } label: {
                    Image(systemName: item.icon)
                        .font(.system(size: 19, weight: tab == item ? .semibold : .regular))
                        .foregroundStyle(tab == item ? Theme.primaryText : Theme.secondaryText)
                        .symbolEffect(.bounce, value: tab == item)
                        .frame(width: 66, height: 42)
                        .background {
                            if tab == item {
                                Capsule()
                                    .fill(Theme.pill)
                                    .matchedGeometryEffect(id: "pill", in: pill)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityIdentifier("tab.\(item.rawValue)")
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
        .padding(.bottom, 2)
    }
}
