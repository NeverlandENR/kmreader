//
// ComicRatingBadge.swift
//
//

import SwiftUI

struct ComicRatingBadge: View {
  let rating: ComicRating

  var body: some View {
    Text(rating.label)
      .font(.caption2.weight(.heavy))
      .foregroundColor(.white)
      .padding(.horizontal, 6)
      .padding(.vertical, 2)
      .background {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
          .fill(rating.color)
          .overlay {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
              .strokeBorder(.white.opacity(0.3), lineWidth: 1)
          }
      }
      .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
  }
}

#Preview {
  HStack {
    ForEach(ComicRating.allCases, id: \.self) { rating in
      ComicRatingBadge(rating: rating)
    }
  }
  .padding()
  .background(Color.gray)
}
