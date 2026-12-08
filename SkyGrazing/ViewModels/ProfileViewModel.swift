//
//  MyFeedViewModel.swift
//  SkyGrazing
//
//  Created by nyaago on 2026/08/23.
//

import Foundation
import Observation

@Observable
class ProfileViewModel: FeedViewModelProtocol {
    var isLoading = false
    var isLoadingProfile = false
    var feedPosts: [BskyFeedViewPost] = []
    var deletionFailed = false
    var profile: BskyProfile?

    private var cursor: String?
    private var hasMore = true

    private var limit: Int = 50
    private var moreLimit: Int = 30

    var handle: String?

    init(handle: String) {
        self.handle = handle
    }

    @MainActor
    func onAppear(service: BskyService) {
        guard !isLoading else { return }
        isLoading = true

        Task {
            defer { isLoading = false }
            async let feedResult = fetchFeed(service: service, limit: limit, cursor: nil)
            let feed = await feedResult
            if let feed {
                self.feedPosts = feed.feed ?? []
                self.cursor = feed.cursor
                self.hasMore = feed.cursor != nil
            }
            isLoading = true
        }
    }

    @MainActor
    func onAppearProfile(service: BskyService) {
        guard !isLoading else { return }
        isLoadingProfile = true

        Task {
            defer { isLoadingProfile = false }
            async let profileResult = fetchProfile(service: service)
            self.profile = await profileResult
            isLoadingProfile = true
        }
    }

    
    @MainActor
    func onDisappear() {
        // no polling for my feed
    }

    @MainActor
    func loadMore(service: BskyService) {
        guard !isLoading, hasMore, let cursor else { return }
        isLoading = true

        Task {
            defer { isLoading = false }
            let feed = await fetchFeed(service: service, limit: moreLimit, cursor: cursor)
            if let feed {
                self.feedPosts.append(contentsOf: feed.feed ?? [])
                self.cursor = feed.cursor
                self.hasMore = feed.cursor != nil
            }
        }
    }

    /// 最新の投稿を取得し、既存に無い投稿だけを先頭に追加する。投稿直後などに使用する。
    @MainActor
    func reload(service: BskyService) async {
        isLoading = true
        defer { isLoading = false }
        let feed = await fetchFeed(service: service, limit: limit, cursor: nil)
        if let feed {
            let newPosts = (feed.feed ?? []).filter { newPost in
                !self.feedPosts.contains(where: { $0.post.cid == newPost.post.cid })
            }
            if !newPosts.isEmpty {
                self.feedPosts.insert(contentsOf: newPosts, at: 0)
            }
        }
    }

    /// 投稿を削除する。成功したら feedPosts から取り除く。
    @MainActor
    func deletePost(_ post: BskyPostView, service: BskyService) async {
        guard let rkey = post.rkey else { return }
        let request = BskyDeleteRecordRequest(repo: post.author.did, rkey: rkey)
        do {
            _ = try await service.post(request)
            self.feedPosts.removeAll { $0.post.cid == post.cid }
        } catch {
            print("delete post error: \(error)")
            self.deletionFailed = true
        }
    }

    private func fetchProfile(service: BskyService) async -> BskyProfile? {
        guard let handle else {
            print("handle can't be nil")
            return nil
        }
        let request = BskyProfileRequest(actor: handle)
        do {
            return try await service.fetch(request)
        } catch {
            print("profile error: \(error)")
            return nil
        }
    }

    private func fetchFeed(service: BskyService, limit: Int, cursor: String?) async -> BskyFeedPage? {
        guard let handle else {
            print("handle can't be nil")
            return nil
        }
        let request = BskyAuthorFeedRequest(actor: handle, limit: limit, cursor: cursor)
        do {
            return try await service.fetch(request)
        } catch {
            print("feed error: \(error)")
            return nil
        }
    }
}
