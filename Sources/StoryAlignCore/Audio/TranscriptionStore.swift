//
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Rich Waters
//

import Foundation

public struct TranscriptonStoreContext {
    public let audioFileName: String
    public let audioFileIndex:Int
    public let pcmSamplesHash:String
    public let transcriberId:String
    public let transcriberConfigHash:String
}


public protocol TranscriptionStore : Sendable {
    func store(data: Data, key: String, context: TranscriptonStoreContext) async throws
    func fetch(key: String, context: TranscriptonStoreContext ) async throws -> Data?
}


extension TranscriptionStore {
    func buildKey( from context:TranscriptonStoreContext ) -> String {
        let key = "v1::\(context.pcmSamplesHash)::transcriberId:\(context.transcriberId)::options:\(context.transcriberConfigHash)"
        return key.sha256
    }
    
    func fetch( using context:TranscriptonStoreContext ) async throws -> RawTranscription? {
        let key = self.buildKey(from: context)
        guard let transcriptionData = try await self.fetch(key:key, context: context) else {
            return nil
        }
        let jsonData = try transcriptionData.gunzipped()
        let rawTranscription = try JSONDecoder().decode(RawTranscription.self, from: jsonData)
        return rawTranscription
    }
    
    func store( rawTranscription:RawTranscription, using context:TranscriptonStoreContext) async throws {
        let data = try JSONEncoder().encode(rawTranscription).gzipped()
        let key = buildKey(from: context)
        try await self.store(data: data, key: key, context: context)
    }
}
