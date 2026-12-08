//
//  FeedViewModelProtocol.swift
//  SkyGrazing
//
//  Created by nyaago on 2026/06/22.
//

import Foundation
import Observation

@MainActor
protocol FeedViewModelProtocol: Observable, AnyObject {
    var handle: String? { get }
    var isLoading: Bool { get }
    var feedPosts: [BskyFeedViewPost] { get }
    /// 投稿削除に失敗したときに true になる。アラート表示用。
    var deletionFailed: Bool { get set }
    func onAppear(service: BskyService)
    func onDisappear()
    func loadMore(service: BskyService)
    /// 最新の投稿を取得し直し、feedPosts を先頭から置き換える。
    func reload(service: BskyService) async
    /// 投稿を削除し、成功したら feedPosts から取り除く。
    func deletePost(_ post: BskyPostView, service: BskyService) async
}
extension FeedViewModelProtocol {
    var displayPosts: [FeedPostWrapper] {
        feedPosts.map { FeedPostWrapper.from($0) }
    }
}

